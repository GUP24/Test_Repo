CREATE PROCEDURE stage.sp_JobLogic_Ptek_P02_ADP_Payroll
        ( 
		        @intEmployersID  as int, 
		        @intJobsID    as int, 
		        @intLogLoadID  as int, 
		        @intTestMode  as int, 
		        @intAuditMode  as int, 
		        @intTrackChanges  as int 
        ) 


AS


/******************************************************************
Purpose :	This Proc will run Job specific logic for the Proprietary data feed from **Employer** to **Carrier**

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Christopher Richards		10/22/2001

History:	
		
12/12/2001	Christopher Richards		Added Audit Items TestMode = 2, and it will not It will give Everyone that has 
										coverage's

03/17/2005	Nathan Johnson				Changed the Consolidation proc to use @intJobsID parameter,	for Concurrency.
		
07/05/2005	Richard Collins				Replaced Consolidation logic with Standard procedure function call
			
08/05/2005	Thuy Bui					Added code not to send inserted record if they were sent before (in History)
										Cleaned up code
										
09/28/2005	Thuy Bui					TD #224
										PTEK Outbound P02 Payroll person changed deduction but didn't get sent over on ADP
										Added logic to compare against archive data w/o error for
										
11/18/2005	Thuy Bui 					TD #533
										Deirdre, there is code to identify NewDedCode Records. This code compares data 
										from the current pull against the archive for records that was sent before 
										(i.e. ErrorFlag is NULL). There is one medical record in the archive but it is 
										marked as error because it was sent before as an inserted record. I am taking out 
										the ErrorFlag is NULL condition and queue the job to pull a test file.										
										
08/01/2006	Richard W Collins			TD #922
										Converted to DP.NET
										

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= xx
SET		@intJobsID 			= xxx
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Ptek_P02_ADP_Payroll]	@intEmployersID, 
													@intJobsID,
													@intLogLoadID,
													@intTestMode,
													@intAuditMode,
													@intTrackChanges
*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)
DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)


/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= xx
	SET		@intJobsID 			= xxx
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Ptek_P02_ADP_Payroll'


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
SET @varLogMsg = 'sp_DATAOUT_Ptek_P02'

exec sp_DATAOUT_Ptek_P02	@intEmployersID, @intJobsID
							


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
		Additional Mapping (if any)
*************************************************************************/

/*************************************************************************
EDIT CHECKS
*************************************************************************/
EXEC sp_ec_codecheck 		@intEmployersID, @intJobsID, 'DataOutADP', 'DeductionCode'



/*************************************************************************
CONVERSION
*************************************************************************/
SET @varLogMsg = 'Conversions'

exec sp_Conversion			@intEmployersID, @intJobsID, 'DataOutADP'


/*************************************************************************
EDIT CHECKS
*************************************************************************/
--Mandatory Field Not Sent
EXEC sp_ec_nullcheck @intJobsID, 'DataOutADP', 'CompanyCode'
EXEC sp_ec_nullcheck @intJobsID, 'DataOutADP', 'FileNo'
EXEC sp_ec_nullcheck @intJobsID, 'DataOutADP', 'DeductionCode'


--Numeric Check
EXEC sp_ec_isnumeric @intJobsID, 'DataOutADP', 'DeductionAmount'


--	Error 1008, "Ded Code with No Ded Amount"
UPDATE 	DataOutADP
SET 	ErrorFlag = 1
WHERE 	CHARINDEX('~', DeductionCode) = 0
AND 	(DeductionAmount IS NULL OR LTRIM(RTRIM(DeductionAmount)) = '')
AND 	mapJobsID = @intJobsID

	
INSERT 	INTO mapErrors
SELECT 	mapJobsID, 1008, RecordID, 'DeductionCode', 'DataOutADP', NULL,'E',0,1
FROM 	DataOutADP
WHERE 	CHARINDEX('~', DeductionCode) = 0
AND 	(DeductionAmount IS NULL OR LTRIM(RTRIM(DeductionAmount)) = '')
AND 	mapJobsID = @intJobsID


--	Error 1009, "Ded Amt with Term Ded Code"
UPDATE 	DataOutADP
SET 	ErrorFlag = 1
WHERE 	CHARINDEX('~',DeductionCode) > 0
AND 	(DeductionAmount IS NOT NULL OR LTRIM(RTRIM(DeductionAmount)) != '')
AND 	mapJobsID = @intJobsID


INSERT INTO mapErrors
SELECT 	mapJobsID, 1009, RecordID, 'DeductionCode', 'DataOutADP', NULL,'E',0,1
FROM 	DataOutADP
WHERE 	CHARINDEX('~',DeductionCode) > 0
AND 	(DeductionAmount IS NOT NULL OR LTRIM(RTRIM(DeductionAmount)) != '')
AND 	mapJobsID = @intJobsID

								
	

							
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
BUSINESS RULE
*************************************************************************/

SET @varLogMsg = 'Business Rules'

--	Update the Deduction Amount to 2 Decimal
UPDATE 	DataOUTADP
SET	 	DeductionAmount = LTRIM(RTRIM(STR(DeductionAmount,15,2)))
WHERE 	DeductionAmount IS NOT NULL
AND 	(ErrorFlag IS NULL or ErrorFlag = 0)


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
IF @intTrackChanges = 1 
	BEGIN
		/***********************
		DETECT CHANGES
		I 		= New Records based on SSN and Product (We don't send New Records with CoverageEndDate
		NDedC	= New Deduction Code - Person Switched Options
		NDedA	= New Deduction Amount for the Same Product / Option
		DedTm	= Coverage Ended (Current Record has a coverage End, Previous Record Did not)
		TERMD 	= Records that were on Previous Pull, but not on Current Pull
					(This could happen where a future coverage is approved, sent
					and then Changed to Not Approved - it would not be pulled, because it would 
					still be sitting in the App Table)
		Chnge	= These are Terminated Deduction where 
					--the Person Changed Deductions, we Terminated the Old One
					--The Current Coverage Ended, we add back the old One
		TERMA	= The Person was Term'd, now they are Active.
		***********************/
		
		
		/*******************************
		Delete the Old Items - 1/8/2003 - CCR
		*******************************/
		DELETE	DO
		FROM	DataOutADP DO
				INNER JOIN camProducts PROD	ON 	DO.ProductsID = PROD.ProductsID
		WHERE	DO.CoverageEndDate IS NOT NULL
		AND		CAST(DO.CoverageEndDate AS datetime)	< 	CAST(PROD.ProductPlanStartDate AS datetime)
		
		
		DELETE	DO
		FROM	DataOutADP DO
				INNER JOIN ArchiveDataOutADP_Term DOT	ON 	DO.mapJobsID 		= 	DOT.mapJobsID
														AND DO.CompanyCode 		= 	DOT.CompanyCode
														AND DO.SSN 				= 	DOT.SSN
														AND DO.DeductionCode 	= 	DOT.DeductionCode
														AND ISNULL(DO.CoverageEndDate, '') 	= 	ISNULL(DOT.CoverageEndDate, '')
		WHERE	DO.mapJobsID = @intJobsID
		
		DELETE	DO
		FROM	ArchiveDataOutADP DO
				INNER JOIN ArchiveDataOutADP_Term DOT	ON 	DO.mapJobsID 		= 	DOT.mapJobsID
														AND DO.CompanyCode 		= 	DOT.CompanyCode
														AND DO.SSN 				= 	DOT.SSN
														AND DO.DeductionCode 	= 	DOT.DeductionCode
														AND ISNULL(DO.CoverageEndDate, '') 	= 	ISNULL(DOT.CoverageEndDate, '')
		WHERE	DO.mapJobsID = @intJobsID
		
		
		IF @intTestMode != 2
			BEGIN
				/***************************	
				--Ident New Records
				***************************/
				UPDATE 	DO
				SET 	ActionFlag = 'I'
				FROM 	DataOutADP DO
						LEFT JOIN ArchiveDataOutADP ADO ON 	DO.SSN 			= 	ADO.SSN
														AND DO.ProductsID 	= 	ADO.ProductsID
														AND	DO.CompanyCode 	= 	ADO.CompanyCode
														AND	DO.FileNo 		= 	ADO.FileNo
				WHERE 	DO.mapJobsID = @intJobsID
				AND 	ADO.SSN IS NULL
				AND 	(
							DO.ErrorFlag IS NULL 
							OR 
							DO.ErrorFlag <> 1
						)
		
		
				/***************************	
				--If New Record Has CoverageEndDate DO NOT Write it to the file
				***************************/
				UPDATE 	DataOutADP
				SET 	ErrorFlag = 2
				WHERE 	ActionFlag = 'I' 
				AND		(
							CoverageEndDate IS NOT NULL
							OR 
							CoverageEndDate > GetDate()
						)
		
		
				/***************************	
				--Ident NewDedCode Records
				***************************/
				UPDATE 	DO
				SET 	ActionFlag = 'NDedC'
				FROM 	DataOutADP DO
						INNER JOIN ArchiveDataOutADP ADO 	ON 	DO.SSN 				= 	ADO.SSN
															AND DO.ProductsID 		= 	ADO.ProductsID
															AND	DO.CompanyCode 		= 	ADO.CompanyCode
															AND	DO.FileNo 			= 	ADO.FileNo
															AND DO.DeductionCode 	!= 	ADO.DeductionCode
				WHERE 	DO.mapJobsID = @intJobsID
				AND 	(
							DO.ErrorFlag IS NULL 
							OR 
							DO.ErrorFlag <> 1
						)
		
		
				/***************************	
				--If Deduction Change Record Has CoverageEndDate DO NOT Write it to the file
				***************************/
				UPDATE 	DataOutADP
				SET 	ErrorFlag = 3
				WHERE 	ActionFlag = 'NDedC' 
				AND		(
							CoverageEndDate IS NOT NULL
							OR 
							CoverageEndDate > GetDate()
						)
						
		
				/***************************	
				--Ident NewDedAmount Only
				***************************/
				UPDATE 	DO
				SET 	ActionFlag = 'NDedA'
				FROM 	DataOutADP DO
						INNER JOIN ArchiveDataOutADP ADO 	ON 	DO.SSN 				= 	ADO.SSN
															AND DO.ProductsID 		= 	ADO.ProductsID
															AND	DO.CompanyCode 		= 	ADO.CompanyCode
															AND	Do.FileNo 			= 	ADO.FileNo
															AND DO.DeductionCode 	= 	ADO.DeductionCode
															AND DO.DeductionAmount 	!=	ADO.DeductionAmount
				WHERE 	DO.mapJobsID = @intJobsID
				AND 	DO.CoverageEndDate IS NULL
				AND 	(
							DO.ErrorFlag IS NULL 
							OR 
							DO.ErrorFlag <> 1
						)
		
		
				/***************************	
				--If Deduction Amount Change Record Has CoverageEndDate DO NOT Write it to the file
				***************************/
				UPDATE 	DataOutADP
				SET 	ErrorFlag = 4
				WHERE 	ActionFlag = 'NDedA' 
				AND		(
							CoverageEndDate IS NOT NULL
							OR 
							CoverageEndDate > GetDate()
						)
		
		
				/***************************	
				--Send the Record where the Person went from Term to Active
				***************************/
				UPDATE 	DO
				SET 	ActionFlag = 'TERMA'
				FROM 	DataOutADP DO
						INNER JOIN ArchiveDataOutADP ADO 	ON 	DO.SSN 				= 	ADO.SSN
															AND DO.ProductsID 		= 	ADO.ProductsID
															AND	DO.CompanyCode 		= 	ADO.CompanyCode
															AND	Do.FileNo 			= 	ADO.FileNo
															AND DO.DeductionCode 	= 	ADO.DeductionCode
															AND	DO.mapJobsID 		= 	ADO.mapJobsID
				WHERE 	DO.mapJobsID = @intJobsID
				AND 	DO.CoverageEndDate IS NULL
				AND 	ADO.CoverageEndDate IS NOT NULL
				AND 	CHARINDEX('-', DO. DeductionCode) = 0
				AND 	(
							DO.ErrorFlag IS NULL 
							OR 
							DO.ErrorFlag <> 1
						)
		
		
				/***************************	
				--Add Records That their Coverage has ended
				***************************/
				UPDATE 	DO
				SET 	ActionFlag = 'DedTm', 
						ErrorFlag = 5
				FROM 	DataOutADP DO
						INNER JOIN ArchiveDataOutADP ADO 	ON 	DO.SSN 				= 	ADO.SSN
															AND DO.ProductsID 		= 	ADO.ProductsID
															AND	DO.CompanyCode 		= 	ADO.CompanyCode
															AND	DO.FileNo 			= 	ADO.FileNo
															AND DO.DeductionCode 	= 	ADO.DeductionCode
				WHERE 	DO.mapJobsID = @intJobsID
				AND 	DO.CoverageEndDate IS NOT NULL
				AND 	ADO.CoverageEndDate IS NULL
				AND 	(
							DO.ErrorFlag IS NULL 
							OR 
							DO.ErrorFlag <> 1
						)
						
		
				INSERT 	INTO DataOutADP (mapEmployersID, mapJobsID, mapFileLoadLogID, CompanyCode, FileNo, DeductionCode, CoverageEndDate, ActionFlag)
				
				SELECT 	mapEmployersID, mapJobsID, mapFileLoadLogID, CompanyCode, FileNo, '~' + DeductionCode, CoverageEndDate, 'Chnge'
				FROM 	DataOutADP
				WHERE 	ActionFlag = 'DedTm'
				AND 	mapJobsID = @intJobsID
				AND 	(
							ErrorFlag IS NOT NULL 
							OR 
							ErrorFLAG <> 1
						)
		
		
				/***************************	
				--Add Records that Have Terminated - Don't exist in the Pull Any longer
				***************************/
				INSERT 	INTO DataOutADP (mapEmployersID, mapJobsID, mapFileLoadLogID, CompanyCode, FileNo, DeductionCode, 
							ProductsID, OptionsID, CoverageBeginDate, CoverageChangeDate, SSN, ActionFlag)
							
				SELECT 	ADO.mapEmployersID, ADO.mapJobsID, @intLogLoadID, ADO.CompanyCode, ADO.FileNo, '~' + ADO.DeductionCode, 
						ADO.ProductsID, ADO.OptionsID, ADO.CoverageBeginDate, ADO.CoverageChangeDate, ADO.SSN, 'TERMD'
				FROM 	ArchiveDataOutADP ADO
						LEFT JOIN DataOutADP DO 	ON 	ADO.SSN 		= 	DO.SSN
													AND ADO.ProductsID 	= 	DO.ProductsID
													AND	DO.CompanyCode 	= 	ADO.CompanyCode
													AND	DO.FileNo 		= 	ADO.FileNo
				WHERE	ADO.mapJobsID = @intJobsID
				AND 	DO.SSN IS NULL
				AND 	CHARINDEX('-', ADO.DeductionCode) = 0
				AND		ADO.CoverageEndDate IS NULL
				
		
				/***************************	
				--Add back the Term'd Deduction Code
				***************************/
				INSERT 	INTO DataOutADP (mapEmployersID, mapJobsID, mapFileLoadLogID, CompanyCode, FileNo, DeductionCode, ActionFlag)
				
				SELECT 	ADO.mapEmployersID, ADO.mapJobsID, @intLogLoadID, ADO.CompanyCode, ADO.FileNo, '~' + ADO.DeductionCode, 'Chnge'
				FROM 	ArchiveDataOutADP ADO
						INNER JOIN DataOutADP DO 	ON 	ADO.SSN 		= 	DO.SSN
													AND ADO.ProductsID 	= 	DO.ProductsID
													AND	DO.CompanyCode 	= 	ADO.CompanyCode
													AND	DO.FileNo 		= 	ADO.FileNo
				WHERE 	DO.mapEmployersID = @intEmployersID
				AND 	DO.mapJobsID = @intJobsID
				AND 	DO.ActionFlag = 'NDedC'				
		
		
				/*****************************************
						TNB 08/05/2005
						Err records that were sent as "I" before
				*****************************************/
				UPDATE	DO
				SET 	[ErrorFlag] = 99
				FROM 	DataOutADP AS DO
						INNER JOIN ArchiveDataOutADPHistory AS ADOH	ON 	ADOH.[mapJobsID] 		= 	DO.[mapJobsID]
																	AND ADOH.[PersonsID] 		= 	DO.[PersonsID]
																	AND ADOH.[ProductsID] 		= 	DO.[ProductsID]
																	AND ADOH.DeductionCode 		= 	DO.DeductionCode
																	AND ADOH.DeductionAmount 	=	DO.DeductionAmount
																	AND ISNULL(ADOH.[ActionFlag], '') = 'I'
																	AND	ADOH.[ErrorFlag] 		IS 	NULL
				WHERE 	DO.[mapJobsID] = @intJobsID
				AND		DO.[ErrorFlag] IS NULL
				AND		ISNULL(DO.[ActionFlag], '') = 'I'
		
		
				--Log the People to the Archive Table, and Deletions from the Archive Table to the ArchiveHistory Table
				--Do Not Perform this if We are in TEST MODE
				IF @intTestMode = 0
					BEGIN
						/*****************************************
						--Insert New Records
						*****************************************/
						INSERT 	INTO ArchiveDataOutADP
		
						SELECT 	* 
						FROM 	DataOutADP 
						WHERE  	mapJobsID = @intJobsID
						AND 	ActionFlag = 'I'
						AND 	(ErrorFlag IS NULL OR ErrorFlag <> 1)
		
		
						/*******************************************			
						--Insert Records with New Ded --Code--
						*******************************************/
						--Insert into ArchiveHistory Recrods that are going to be replaced
						INSERT 	INTO ArchiveDataOutADPHistory
						
						SELECT 	ADO.*
						FROM 	ArchiveDataOutADP ADO
								INNER JOIN DataOutADP DO 	ON 	ADO.mapJobsID 		= 	DO.mapJobsID
															AND	ADO.SSN 			= 	DO.SSN
															AND	ADO.CompanyCode 	= 	DO.CompanyCode
															AND	ADO.FileNo 			= 	DO.FileNo
															AND ADO.ProductsID 		= 	DO.ProductsID
						WHERE 	DO.mapJobsID = @intJobsID
						AND 	DO.ActionFlag = 'NDedC'
						AND 	(
									DO.ErrorFlag IS NULL 
									OR 
									DO.ErrorFlag <> 1
								)
		
						--Delete Records in the Archive Table that will be replaced
						DELETE 	ADO
						FROM 	ArchiveDataOutADP ADO 
								INNER JOIN DataOutADP DO 	ON 	DO.mapJobsID 	= 	ADO.mapJobsID
															AND	DO.SSN 			= 	ADO.SSN
															AND DO.ProductsID 	= 	ADO.ProductsID
															AND	DO.CompanyCode 	= 	ADO.CompanyCode
															AND	DO.FileNo 		= 	ADO.FileNo
						WHERE  	DO.mapJobsID = @intJobsID
						AND 	DO.ActionFlag = 'NDedC'
						AND 	(
									DO.ErrorFlag IS NULL 
									OR 
									DO.ErrorFlag <> 1
								)
								
		
						--Insert the Replacement records into the Archive Table
						INSERT 	INTO ArchiveDataOutADP
						
						SELECT 	*
						FROM 	DataOutADP
						WHERE  	mapJobsID = @intJobsID
						AND 	ActionFlag = 'NDedC'
						AND 	(
									ErrorFlag IS NULL 
									OR 
									ErrorFlag <> 1
								)
		
		
						/*******************************************			
						--Insert Records with That went from TERM to ACTIVE
						*******************************************/
						--Insert into ArchiveHistory Recrods that are going to be replaced
						INSERT 	INTO ArchiveDataOutADPHistory
						
						SELECT 	ADO.*
						FROM 	ArchiveDataOutADP ADO
								INNER JOIN DataOutADP DO 	ON 	ADO.SSN 			= 	DO.SSN
															AND	ADO.CompanyCode 	= 	DO.CompanyCode
															AND	ADO.FileNo 			= 	DO.FileNo
															AND ADO.ProductsID 		= 	DO.ProductsID
															AND	ADO.mapJobsID 		= 	DO.mapJobsID
						WHERE 	DO.mapJobsID = @intJobsID
						AND 	DO.ActionFlag = 'TERMA'
						AND 	(
									DO.ErrorFlag IS NULL 
									OR 
									DO.ErrorFlag <> 1
								)
								
		
						--Delete Records in the Archive Table that will be replaced
						DELETE 	ADO
						FROM 	ArchiveDataOutADP ADO 
								INNER JOIN DataOutADP DO 	ON 	DO.SSN 			= 	ADO.SSN
															AND	DO.CompanyCode 	= 	ADO.CompanyCode
															AND	DO.FileNo 		= 	ADO.FileNo
															AND DO.ProductsID 	= 	ADO.ProductsID
															AND	DO.mapJobsID 	= 	ADO.mapJobsID
						WHERE  	DO.mapJobsID = @intJobsID
						AND 	DO.ActionFlag = 'TERMA'
						AND 	(
									DO.ErrorFlag IS NULL 
									OR 
									DO.ErrorFlag <> 1
								)
		
						--Insert the Replacement records into the Archive Table
						INSERT 	INTO ArchiveDataOutADP
						
						SELECT 	*
						FROM 	DataOutADP
						WHERE  	mapJobsID = @intJobsID
						AND 	ActionFlag = 'TERMA'
						AND 	(
									ErrorFlag IS NULL 
									OR 
									ErrorFlag <> 1
								)
								
		
						/*******************************************			
						--Insert Records with New Ded --AMOUNT--
						*******************************************/
						--Insert into ArchiveHistory Recrods that are going to be replaced
						INSERT 	INTO ArchiveDataOutADPHistory
						
						SELECT 	ADO.*
						FROM 	ArchiveDataOutADP ADO
								INNER JOIN DataOutADP DO 	ON 	ADO.mapJobsID 		= 	DO.mapJobsID
															AND	ADO.SSN 			= 	DO.SSN
															AND	ADO.CompanyCode 	= 	DO.CompanyCode
															AND	ADO.FileNo 			= 	DO.FileNo
															AND ADO.ProductsID 		= 	DO.ProductsID
															AND ADO.DeductionCode 	= 	DO.DeductionCode
						WHERE  	DO.mapJobsID = @intJobsID
						AND 	DO.ActionFlag = 'NDedA'
						AND 	(
									DO.ErrorFlag IS NULL 
									OR 
									DO.ErrorFlag <> 1
								)
								
		
						--Delete Records in the Archive Table that will be replaced
						DELETE 	ADO
						FROM 	ArchiveDataOutADP ADO 
								INNER JOIN DataOutADP DO 	ON 	DO.mapJobsID 		= 	ADO.mapJobsID
															AND	DO.SSN 				= 	ADO.SSN
															AND DO.ProductsID 		= 	ADO.ProductsID
															AND	DO.CompanyCode 		= 	ADO.CompanyCode
															AND	DO.FileNo 			= 	ADO.FileNo
															AND DO.DeductionCode 	= 	ADO.DeductionCode
						WHERE  	DO.mapJobsID = @intJobsID
						AND 	DO.ActionFlag = 'NDedA'
						AND 	(
									DO.ErrorFlag IS NULL 
									OR 
									DO.ErrorFlag <> 1
								)
		
						--Insert the Replacement records into the Archive Table
						INSERT 	INTO ArchiveDataOutADP
						
						SELECT 	*
						FROM 	DataOutADP
						WHERE  	mapJobsID = @intJobsID
						AND 	ActionFlag = 'NDedA'
						AND 	(
									ErrorFlag IS NULL 
									OR 
									ErrorFlag <> 1
								)
		
		
						/*******************************************			
						--Insert Records with --COVERAGE END DATES--
						*******************************************/
						--Insert into ArchiveHistory Recrods that are going to be replaced
						INSERT 	INTO ArchiveDataOutADPHistory
							SELECT 	ADO.*
							FROM 	ArchiveDataOutADP ADO
									INNER JOIN DataOutADP DO ON ADO.SSN = DO.SSN
											AND	DO.CompanyCode = ADO.CompanyCode
											AND	DO.FileNo = ADO.FileNo
											AND ADO.ProductsID = DO.ProductsID
											AND ADO.DeductionCode = DO.DeductionCode
							WHERE  	DO.mapEmployersID = @intEmployersID
							AND 	DO.mapJobsID = @intJobsID
							AND 	ADO.mapEmployersID = @intEmployersID
							AND 	ADO.mapJobsID = @intJobsID
							AND 	DO.ActionFlag = 'DedTm'
							AND 	(DO.ErrorFlag IS NULL 
									OR DO.ErrorFlag <> 1)
		
						--Delete Records in the Archive Table that will be replaced
						DELETE 	ADO
						FROM 	ArchiveDataOutADP ADO 
								INNER JOIN DataOutADP DO ON DO.SSN = ADO.SSN
											AND	DO.CompanyCode = ADO.CompanyCode
											AND	DO.FileNo = ADO.FileNo
											AND DO.ProductsID = ADO.ProductsID
											AND DO.DeductionCode = ADO.DeductionCode
						WHERE  	DO.mapEmployersID = @intEmployersID
						AND 	DO.mapJobsID = @intJobsID
						AND 	ADO.mapEmployersID = @intEmployersID
						AND 	ADO.mapJobsID = @intJobsID
						AND 	DO.ActionFlag = 'DedTm'
						AND 	(DO.ErrorFlag IS NULL 
								OR DO.ErrorFlag <> 1)
		
						--Insert the Replacement records into the Archive Table
						INSERT 	INTO ArchiveDataOutADP
							SELECT 	*
							FROM 	DataOutADP
							WHERE  	mapEmployersID = @intEmployersID
							AND 	mapJobsID = @intJobsID
							AND 	ActionFlag = 'DedTm'
							AND 	(ErrorFlag IS NULL 
									OR ErrorFlag <> 1)
		
		
						/*******************************************			
						--DELETE-- Records That don't appear on the Feed anymore
						*******************************************/
						--Insert into ArchiveHistory Recrods that are going to be replaced
						INSERT 	INTO ArchiveDataOutADPHistory
						
						SELECT 	ADO.*
						FROM 	ArchiveDataOutADP ADO
								INNER JOIN DataOutADP DO 	ON 	ADO.mapJobsID 		= 	DO.mapJobsID
															AND	ADO.SSN 			= 	DO.SSN
															AND	ADO.CompanyCode 	= 	DO.CompanyCode
															AND	ADO.FileNo 			= 	DO.FileNo
															AND ADO.ProductsID 		= 	DO.ProductsID
															AND ADO.OptionsID 		= 	DO.OptionsID
						WHERE  	DO.mapJobsID = @intJobsID
						AND 	DO.ActionFlag = 'TERMD'
						AND 	(
									DO.ErrorFlag IS NULL 
									OR 
									DO.ErrorFlag <> 1
								)
								
		
						--Delete Records in the Archive Table that will be replaced
						DELETE 	ADO
						FROM 	ArchiveDataOutADP ADO 
								INNER JOIN DataOutADP DO 	ON 	DO.mapJobsID 		= 	ADO.mapJobsID
															AND	DO.SSN 				= 	ADO.SSN
															AND	DO.CompanyCode 		= 	ADO.CompanyCode
															AND	DO.FileNo 			= 	ADO.FileNo
															AND DO.ProductsID 		= 	ADO.ProductsID
															AND DO.OptionsID 		= 	ADO.OptionsID
						WHERE  	DO.mapJobsID = @intJobsID
						AND 	DO.ActionFlag = 'TERMD'
						AND 	(
									DO.ErrorFlag IS NULL 
									OR 
									DO.ErrorFlag <> 1
								)
					END
			END
		ELSE
			BEGIN
				-- If testmode = 2, do not send old terminated record
				UPDATE 	DataOutADP
				SET 	ErrorFlag = 6
				WHERE 	mapJobsID = @intJobsID
				AND		(	
							CoverageEndDate IS NOT NULL
							OR 
							CoverageEndDate < GetDate()
						)
			END
		
		
		--UPDATE All the records that Should not be sent out on the file
		IF @intTestMode = 2
			BEGIN
				UPDATE 	DataOUTADP
				SET 	ErrorFlag = 7
				WHERE 	CHARINDEX('-', DeductionCode) > 0
			END
		ELSE	
			BEGIN
				UPDATE 	DataOUTADP
				SET 	ErrorFlag = 8
				WHERE 	ActionFlag IS NULL
				OR 		CHARINDEX('-',DeductionCode) > 0
			END	
		
		SET @varLogMsg = 'Track Changes Logic'

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

	END
	

/*************************************************************************
	Date Formatting for Terms added back (if needed)
*************************************************************************/
--EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAED', 'DependentCareEligDate',				999, 	0

/*
SET @varLogMsg = 'Term add-back Formatting'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Term add-back Formatting'
*/

/*************************************************************************
	 HEADER / TRAILER
*************************************************************************/
/*
SET @varLogMsg = 'HEADER / TRAILER'	



IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
		END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

*/


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 10 THEN 'Error at ' + @varLogMsg
			ELSE 'General Error at #' + Cast(@intError as varchar)
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0
	
	
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
