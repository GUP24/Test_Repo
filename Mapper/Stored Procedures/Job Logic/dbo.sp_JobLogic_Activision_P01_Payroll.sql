CREATE PROCEDURE [Stage].[sp_JobLogic_Activision_P01_Payroll]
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
			data feed for Payroll from Campus to Activision

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Thuy Bui				06/10/2004

History:	Thuy Bui				06/10/2004	Created

			Richard W Collins		08/16/2005	Updated per ISD 2005.04
												New DEDUCTION field logic used when determining amount for 4 new products 
												that were added to the BENEFIT field
			
			Thuy Bui				10/06/2005	Activision-P01-Payroll: ISD changes from 2005.03 not made
			
			Richard W Collins		07/05/2006	Converted to DP.NET

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 957
SET		@intJobsID 			= 514
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Activision_P01_Payroll]	@intEmployersID, 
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

	SET 	@intEmployersID		= 957
	SET		@intJobsID 			= 514
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Activision_P01_Payroll'


/*************************************************************************
CLIENT SPECIFIC TABLES
Move the information to the CLIENT SPECIFIC TABLES
*************************************************************************/
SET @varLogMsg = 'Dynamic Mapping'

EXEC sp_br_DynamicMapping	@intEmployersID, 
							@intJobsID, 
							@intLogLoadID, 
							1
							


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
	Add a record for Products 8,14,16,18
*************************************************************************/
INSERT 	INTO DataOutActivisionPayrollP01
	 	(
	 	[mapEmployersID], 
		[mapJobsID], 
		[mapFileLoadLogID], 
		[PersonsID], 
		[SubscriberMapperID], 
		[IsSubscriber], 
		[PersonsMapperID], 
		[MapperID], 
		[ORGFIELD1ID], 
		[RECORD_ID], 
		[SSN], 
		[FIRST_NAME], 
		[LAST_NAME], 
		[BENEFIT], 
		[COVERAGE_LEVEL],   -- 
		[EFFECTIVE_DATE], 
		[DEPARTMENT], 
		[LOCATION_COMP_ID], 
		[DATE_OF_TERM], 
		[DEDUCTION], 
		[OptionBAFFCode], 
		[ProductBAFFCode], 
		[CoverageLevelBAFFCode], 
		[CampusProductsID], 
		[CampusOptionsID], 
		[CampuseeCoverageLevelsID], 
		[IncludeInFile], 
		[ArchiveData]
		)
		(
		SELECT 	DISTINCT 
				@intEmployersID, 
				@intJobsID, 
				@intLogLoadID, 
				[P].[PersonsID], 
				[P].[MapperID], 
				1, 
				[P].[MapperID], 
				[P].[MapperID], 
				[COrg].[EmployerKey], 
				'E', 
				[P].[SSN], 
				[P].[FirstName], 
				[P].[LastName], 
				'SUPP',   -- Benefit
				'0', 		-- CoverageLevel
				NULL, 		-- Effective Date
				[P].[Department], 
				[COrg].[OrgFieldValue], 
				NULL, 	-- Date of Term
				NULL, 	-- Deduction
				NULL, 
				'999', 	-- Combined BAFF Code for products 8,14,16,18 for Track changes purposes.
				NULL, 
				NULL, 
				NULL, 
				NULL, 
				1, 
				1
		FROM 	Persons50 AS P
				INNER JOIN camEmployersLocation AS EL	ON 	EL.[EmployersID] 			= 	P.[EmployersID]
														AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
				INNER JOIN PersonCoverage50 AS PC		ON 	PC.[mapJobsID] 				= 	P.[mapJobsID]
														AND	PC.[EmployersID] 			= 	P.[EmployersID]
														AND	PC.[PersonsID] 				= 	P.[PersonsID]
				INNER JOIN camProducts AS PROD			ON 	PROD.[EmployersID] 			= 	PC.[EmployersID]
														AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
				INNER JOIN camOptions AS OPT			ON 	OPT.[EmployersID] 			= 	PC.[EmployersID]
														AND	OPT.[ProductsID] 			= 	PC.[ProductsID]
														AND OPT.[OptionsID] 			= 	PC.[OptionsID]
				LEFT JOIN PersonOrgValue50 AS Org		ON 	Org.[mapJobsID] 			= 	P.[mapJobsID]
														AND	Org.[EmployersID] 			= 	P.[EmployersID]
														AND	Org.[PersonsID] 			= 	P.[PersonsID]
				LEFT JOIN camOrgFieldsValues31 AS COrg	ON 	COrg.[EmployersID] 			= 	Org.[EmployersID]
														AND	Corg.[OrgFieldID] 			= 	Org.[OrgField1ID]
		WHERE	P.[mapJobsID] = @intJobsID
		AND 	EL.[LocationFlag] = 0
		AND 	PROD.[EmployerKey] IN ('8', '14', '16', '18')
		AND 	OPT.[OptOutFlag] = 0
		)


/***********************************************************
	Update Deduction amount for the 999 record (products 8,14,16,18)
	as the summation of all of the PayPeriodCostPre?
***********************************************************/

Create Table #Deductions
(
	PersonsID	int,
	Deduction	float
)

Insert INTO #Deductions
SELECT	DO.PersonsID, SUM(PC.[PayPeriodCostPost])
FROM	DataOutActivisionPayrollP01 DO
		INNER JOIN	PersonCoverage50 as PC
			ON	DO.[mapJobsID]	=	PC.[mapJobsID]
			AND	DO.[PersonsID]	=	PC.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON PROD.[ProductsID] = PC.[ProductsID]
		INNER JOIN camOptions AS OPT
			ON OPT.[ProductsID] = PC.[ProductsID]
			AND OPT.[OptionsID] = PC.[OptionsID]	
WHERE	DO.[mapJobsID] = @intJobsID
AND 	PROD.[EmployerKey] IN ('8', '14', '16', '18')
AND 	OPT.[OptOutFlag] = 0
AND		PC.[CoverageEndDate] IS NULL
AND		DO.[ProductBAFFCode] = '999'
Group By 
		DO.PersonsID



UPDATE	DO
SET		DO.[DEDUCTION] = D.[Deduction]
FROM	DataOutActivisionPayrollP01 DO
		INNER JOIN	#Deductions as D
			ON	DO.[PersonsID]	=	D.[PersonsID]
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductBAFFCode] = '999'

Drop Table #Deductions

/*************************************************************************
CONVERSION
*************************************************************************/
SET @varLogMsg = 'Conversions'

EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID
								
	

							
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

EXEC sp_br_SSN_To_AllNumeric 	@intEmployersID, @intJobsID, 'DataOutActivisionPayrollP01', 'SSN'

exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionPayrollP01', 'EFFECTIVE_DATE',	101
exec sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutActivisionPayrollP01', 'DATE_OF_TERM',		101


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
		
		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											@vcAdditionalClause	= 
												'
												AND ISNULL(A.[ProductBAFFCode], '''') = ISNULL(B.[ProductBAFFCode], '''')
												',
											@intAddBackTerm		= 1,
											@intAddBackChange	= 0


									
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1

		/**********************************************************************************************	
		--		Set Coverage End Date for termed records
		**********************************************************************************************/
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutActivisionPayrollP01',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'DATE_OF_TERM',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '1',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101,
									@TermOnly				= 1,
									@intUseEmployerKey		= 1


		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutActivisionPayrollP01',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'DATE_OF_TERM',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '2',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101,
									@TermOnly				= 1,
									@intUseEmployerKey		= 1


		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutActivisionPayrollP01',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'DATE_OF_TERM',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '3',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101,
									@TermOnly				= 1,
									@intUseEmployerKey		= 1


		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutActivisionPayrollP01',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'DATE_OF_TERM',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '19',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101,
									@TermOnly				= 1,
									@intUseEmployerKey		= 1


		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutActivisionPayrollP01',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'DATE_OF_TERM',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '20',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101,
									@TermOnly				= 1,
									@intUseEmployerKey		= 1


		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutActivisionPayrollP01',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'DATE_OF_TERM',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '90',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 101,
									@TermOnly				= 1,
									@intUseEmployerKey		= 1


		/**********************************************************************************************	
						Do not send term
		**********************************************************************************************/
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOutActivisionPayrollP01',
									@vcColumnName	= 'DATE_OF_TERM',
									@intTimeOrDays	= 1


		/*************************************************************************
						DEDUCTION
		*************************************************************************/
		UPDATE	DO
		SET		[DEDUCTION] = '0.00'
		FROM	DataOutActivisionPayrollP01 AS DO
		WHERE	[mapJobsID] = @intJobsID
		AND		[DATE_OF_TERM] IS NOT NULL


		IF @@ERROR != 0 
		BEGIN
			SET		@intError = 10
			GOTO 	ERRORHANDLER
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
