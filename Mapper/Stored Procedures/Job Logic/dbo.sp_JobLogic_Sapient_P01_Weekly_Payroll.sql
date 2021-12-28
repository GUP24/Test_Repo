CREATE PROCEDURE [Stage].[sp_JobLogic_Sapient_P01_Weekly_Payroll]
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
Purpose :	This Proc will run Job specific logic for the Proprietary 
			data feed from Campus to Sapient for Payroll Weekly

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Hung Bui			08/20/2002

History:	Hung Bui			08/20/2002	Created

			Thuy Bui			01/07/2005	Per Regina & ISD, do not send Opt out for product 21 & 22

			Richard Collins		07/22/2005	Seperated Out the Archive from the Track Changes section.
			
			Richard Collins		07/27/2005	Removed the following logic per TD #4378:
											* Error out Employee records without EmployeeClockNum
											* Error out Opt-Out records for Products 21,22
											
			Richard Collins		08/03/2006	TD #922 - Converted to DP.NET
			
			Richard Collins		01/05/2007	TD #2037 (BAEDI) and ITG #46912
											- Modified for new Deduction codes

			Richard Collins		09/16/2008	TD #3110 (BAEDI) and ITG #88683
											- 	Modified change logic to include comparison to only
												non-termed records for 'C' ActionFlag				

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 18
SET		@intJobsID 			= 230
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Sapient_P01_Weekly_Payroll]	@intEmployersID, 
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

	SET 	@intEmployersID		= 18
	SET		@intJobsID 			= 230
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Sapient_P01_Weekly_Payroll'


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
SET @varLogMsg = 'sp_DATAOUT_Sapient_P01_Weekly_Payroll'

exec sp_DATAOUT_Sapient_P01_Weekly_Payroll	@intEmployersID, 
											@intJobsID,
											@intLogLoadID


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
CONVERSION
*************************************************************************/
SET @varLogMsg = 'Conversions'

EXEC sp_Conversion 					@intEmployersID, @intJobsID, 'DataOutSapientP01WeeklyPayroll'


							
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

-- BAFF products 14 and 16 deduction amounts need to be added together
create table #TempDeductionAmount
      (
      PersonsMapperID	uniqueidentifier,
      DeductionAmount	float
      )

INSERT	INTO #TempDeductionAmount

SELECT	PersonsMapperID, SUM(CONVERT(float, DeductionAmount))
FROM	DataOutSapientP02SemiMonthlyPayroll AS DO
WHERE	DeductionCode = 'SLI'
GROUP BY
		PersonsMapperID

UPDATE	DO
SET		DeductionAmount = CONVERT(varchar, TDA.DeductionAmount)
FROM	DataOutSapientP01WeeklyPayroll AS DO
		INNER JOIN #TempDeductionAmount AS TDA
			ON TDA.PersonsMapperID = DO.PersonsMapperID
WHERE	CAST(DO.ProductsID AS int) = 14

-- Don't send ProductsID 16
UPDATE	DO
SET		ErrorFlag = 1
FROM	DataOutSapientP01WeeklyPayroll AS DO
WHERE	CAST(DO.ProductsID AS int) = 16

drop table #TempDeductionAmount



-- Round DeductionAmount column to 2 decimals
EXEC sp_br_Roundto2Decimal @intEmployersID, @intJobsID, 'DataOutSapientP01WeeklyPayroll', 'DeductionAmount', 10

UPDATE	DataOutSapientP01WeeklyPayroll
SET		DeductionAmount = '-' + DeductionAmount
WHERE	mapJobsID = @intJobsID
AND		ProductsID = '1'
AND		OptionsID = '99'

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
	
		/*********************************************
				Flag the New Records with a N
		*********************************************/
		SET @varLogMsg = 'sp_Change_Mark_New_Records'
		
		UPDATE	DO
		SET		ActionFlag = 'N'
		FROM	DataOutSapientP01WeeklyPayroll DO
				LEFT JOIN ArchiveDataOutSapientP01WeeklyPayroll ADO 
					ON DO.mapJobsID = ADO.mapJobsID
					AND DO.PersonsMapperID = ADO.PersonsMapperID
					AND DO.ProductsID = ADO.ProductsID
		WHERE	DO.mapJobsID = @intJobsID
		AND		DO.ErrorFlag IS NULL
		AND		ADO.PersonsMapperID IS NULL
		
		/*********************************************
		--Flag the Changed Records with a C
		*********************************************/
		UPDATE	DO
		SET		ActionFlag = 'C'
		FROM	DataOutSapientP01WeeklyPayroll DO
				INNER JOIN ArchiveDataOutSapientP01WeeklyPayroll ADO 
					ON DO.mapJobsID = ADO.mapJobsID
					AND DO.PersonsMapperID = ADO.PersonsMapperID
					AND DO.ProductsID = ADO.ProductsID
					-- TD #3110
					AND	ISNULL(ADO.ActionFlag,'') != 'T'
		WHERE	DO.mapJobsID = @intJobsID
		AND		DO.ErrorFlag IS NULL
		AND		(
				DO.PSIDBatchName != ADO.PSIDBatchName OR
				DO.DeductionCode != ADO.DeductionCode OR
				DO.DeductionAmount != ADO.DeductionAmount
		)


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1



		-- If the Employee Person Status ID changes from 14 (Active) to 4, 10, or 18 (LOA, LOA with Pay, or FMLA) 
		-- and the deduction amounts change, these change records are NOT to be included in the file
		UPDATE	DO
		SET		ActionFlag = NULL
		FROM	DataOutSapientP01WeeklyPayroll AS DO
				INNER JOIN ArchiveDataOutSapientP01WeeklyPayroll AS ADO	
										ON DO.mapJobsID = ADO.mapJobsID
										AND DO.PersonsMapperID = ADO.PersonsMapperID
										AND DO.ProductsID = ADO.ProductsID
		WHERE	DO.mapJobsID = @intJobsID
		AND		DO.ActionFlag = 'C'
		AND		ADO.DeductionCode != 'ATMED'
		AND		(
					(CAST(ADO.eePersonStatusID AS int) != CAST(DO.eePersonStatusID AS int)) AND
					(ADO.DeductionAmount != DO.DeductionAmount) AND
					(ADO.DeductionCode = DO.DeductionCode)
				)


		/*********************************************
		--Flag the Termed Records with a T
		*********************************************/
		-- Termed records in Archive table that have either DeductionCode or DeductionAmount changed
		UPDATE	ADO
		SET		S3Code = 'D',
				ActionFlag = 'T'
		FROM	DataOutSapientP01WeeklyPayroll DO
				INNER JOIN ArchiveDataOutSapientP01WeeklyPayroll ADO 
					ON DO.mapJobsID = ADO.mapJobsID
					AND DO.PersonsMapperID = ADO.PersonsMapperID
					AND DO.ProductsID = ADO.ProductsID
		WHERE	DO.mapJobsID = @intJobsID
		AND		DO.ErrorFlag IS NULL
		AND		(
				DO.PSIDBatchName != ADO.PSIDBatchName OR
				DO.DeductionCode != ADO.DeductionCode OR
				--CAST(DO.DeductionAmount AS float) != CAST(ADO.DeductionAmount AS float)
				DO.DeductionAmount != ADO.DeductionAmount
				)


		-- Termed records in Archive table that have coverageenddate on the pull
		UPDATE	ADO
		SET		S3Code = 'D',
				ActionFlag = 'T'
		FROM	DataOutSapientP01WeeklyPayroll DO
				INNER JOIN ArchiveDataOutSapientP01WeeklyPayroll ADO 
					ON DO.mapJobsID = ADO.mapJobsID
					AND DO.PersonsMapperID = ADO.PersonsMapperID
					AND DO.ProductsID = ADO.ProductsID
					AND DO.OptionsID = ADO.OptionsID
		WHERE	DO.mapJobsID = @intJobsID
		AND		DO.ErrorFlag IS NULL
		AND		DO.CoverageEndDate IS NOT NULL
		AND		ADO.CoverageEndDate IS NULL


		-- Termed records in Archive table that are no longer on the current feed
		UPDATE	ADO
		SET		S3Code = 'D',
				ActionFlag = 'T'
		FROM	ArchiveDataOutSapientP01WeeklyPayroll AS ADO
				LEFT JOIN DataOutSapientP01WeeklyPayroll AS DO
					ON DO.PersonsMapperID = ADO.PersonsMapperID
					AND DO.ProductsID = ADO.ProductsID
		WHERE	ADO.mapJobsID = @intJobsID
		AND		DO.PersonsMapperID IS NULL

		-- Add termed records to this pull
		INSERT	INTO DataOutSapientP01WeeklyPayroll

		SELECT	[mapEmployersID],					-- [mapEmployersID],
				[mapJobsID],						-- [mapJobsID],
				[mapFileLoadLogID],					-- [mapFileLoadLogID],
													-- [RecordID],
				[PersonsID],						-- [PersonsID],
				[PersonsMapperID],					-- [PersonsMapperID],
				[DependentsMapperID],				-- [DependentsMapperID],
				[OrgField2ID],						-- [OrgField2ID],
				[ProductsID],						-- [ProductsID],
				[OptionsID],						-- [OptionsID],
				[CoverageEndDate],					-- [CoverageEndDate],
				[eePersonStatusID],					-- [eePersonStatusID],
				[PSIDBatchName],					-- [PSIDBatchName],
				[EmployeeClockNumber],				-- [EmployeeClockNumber],
				[DeductionCode],					-- [DeductionCode],
				[DeductionAmount],					-- [DeductionAmount],
				[S1Code],							-- [S1Code],
				[S2Code],							-- [S2Code],
				[S3Code],							-- [S3Code],
				[ErrorFlag],						-- [ErrorFlag],
				[ActionFlag] 						-- [ActionFlag] 
		FROM	ArchiveDataOutSapientP01WeeklyPayroll
		WHERE	mapJobsID = @intJobsID
		AND		ActionFlag = 'T'


		--If the Person as Termd, and a record is coming in as a term because of Cost, don't send the new record
		UPDATE	DO
		SET		ActionFlag = NULL
		FROM	DataOutSapientP01WeeklyPayroll AS DO
				INNER JOIN DataOutSapientP01WeeklyPayroll AS DO1
								ON DO.PersonsMapperID = DO1.PersonsMapperID
								AND DO.ProductsID = DO1.ProductsID
		WHERE	DO.mapJobsID = @intJobsID
		AND		DO1.ActionFlag = 'T'
		AND		DO.ActionFlag = 'C'
		AND		DO.CoverageEndDate IS NOT NULL


		/******************************************
				How long should the terminated members remain on the file?
				1 Once
		******************************************/
		UPDATE	DO
		SET 	[ErrorFlag] = 1
		FROM 	DataOutSapientP01WeeklyPayroll AS DO
				INNER JOIN ArchiveDataOutSapientP01WeeklyPayroll AS ADO	ON	ADO.[mapJobsID]						=	DO.[mapJobsID]
																	AND	ADO.[PersonsMapperID]				=	DO.[PersonsMapperID]
																	AND	ADO.[ProductsID]					=	DO.[ProductsID]
																	AND ISNULL(ADO.[CoverageEndDate], '')	= 	ISNULL(DO.[CoverageEndDate], '')
																	AND	ISNULL(ADO.[ActionFlag], '')		=	ISNULL(DO.[ActionFlag], '')
		WHERE 	DO.[mapJobsID] = @intJobsID 
		AND 	DO.[ErrorFlag] IS NULL 
		AND 	ISNULL(DO.[ActionFlag], '') = 'T'


		
		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
		END
		
		SET @varLogMsg = 'Track Changes Logic'

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

	END
	
	
/*************************************************************************
		CONVERSION
		Runninng conversion again for the term record
*************************************************************************/
EXEC sp_Conversion 					@intEmployersID, @intJobsID, 'DataOutSapientP01WeeklyPayroll'


-- Remove dashes from EmployeeClockNumber
EXEC sp_br_ReplaceField @intEmployersID, @intJobsID, 'DataOutSapientP01WeeklyPayroll', 'EmployeeClockNumber', '-', ''	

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
	Select @varSPName = OBJECT_NAME(@@PROCID)
	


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