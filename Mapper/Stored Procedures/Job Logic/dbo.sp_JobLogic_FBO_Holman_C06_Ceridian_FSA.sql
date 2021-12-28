create procedure stage.sp_JobLogic_FBO_Holman_C06_Ceridian_FSA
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
			data feed from FBO Holman to Ceridian FSA

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Thuy Bui				03/30/2004

History:	Thuy Bui				03/30/2004	Created
			Thuy Bui				05/06/2004	Modified
												Trailer record: Added DataAsOfDate grouping
			Thuy Bui				07/09/2004	Modified
												Added FAST_FORWARD to cursor creation
			Richard W Collins		12/06/2004	Modified	
												Added Job Registry Key OE_Flag_DateAsOfDate to seperate OE from CY logic
			Richard W Collins		12/28/2005	Modified	
												TD # 842 - Fixed bug regarding the Termination Add back code.  OE_Flag_DateAsOfDate = NULL
												Fails since the code used to handle this registry key was added to the track changes and cannot be
												executed twice.  Removed code from Interface stored procedure.
												
			Richard W Collins		08/02/2006	Modified
												Converted to DP.NET
												


Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 50
SET		@intJobsID 			= 494
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_FBO_Holman_C06_Ceridian_FSA]	@intEmployersID, 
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

DECLARE	@varTableName			varchar(255)


DECLARE @intHCRA				int
DECLARE @intDCRA				int

DECLARE @decHCRASum				decimal(18, 2)
DECLARE @decDCRASum				decimal(18, 2)

DECLARE	@varActivePlanYear19	varchar(255)
DECLARE	@varActivePlanYear20	varchar(255)
/*
	DECLARE	@intEmployersID		int
	DECLARE	@intJobsID			int
	DECLARE	@intLogLoadID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intEmployersID		= 50
	SET		@intJobsID 			= 494
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_FBO_Holman_C06_Ceridian_FSA'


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
		Remove record that is not part of weekly paycycle "72"
*************************************************************************/
DELETE
FROM	DataOutFBOHolmanC06CeridianFSAWeeklyPart
WHERE	[mapJobsID] = @intJobsID
AND		[EmployeePayCycle] != '72'


/*************************************************************************
		Remove '0' from Zip extension
*************************************************************************/
UPDATE	DO
SET		[Zip] = LEFT([Zip], 5)
FROM	DataOutFBOHolmanC06CeridianFSAWeeklyPart AS DO
WHERE	[mapJobsID] = @intJobsID
AND		LEN(LTRIM(RTRIM([Zip]))) = 10
AND		RIGHT((LTRIM(RTRIM([Zip]))), 4) = '0000'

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
		Round AnnualEmployeePreTaxGoalAmount up to the next whole dollar amount
		SELECT round(@AnnualSalary + ((@RoundScale / 100) * 49), -log10(@RoundScale))
*************************************************************************/
DECLARE	@RoundScale decimal(18, 2)

SET		@RoundScale = 1.00

UPDATE	DO
-- SET		[AnnualEmployeePreTaxGoalAmount] = ROUND(CAST([AnnualEmployeePreTaxGoalAmount] AS decimal(18, 2)), -log10(1000.0))
SET		[AnnualEmployeePreTaxGoalAmount] = CAST(ROUND(CAST([AnnualEmployeePreTaxGoalAmount] AS decimal(18, 2)) + ((@RoundScale / 100) * 49), -log10(@RoundScale)) AS decimal(18, 2))
FROM	DataOutFBOHolmanC06CeridianFSAWeeklyPart AS DO
WHERE	[mapJobsID] = @intJobsID


/*************************************************************************
		CurrentBenefitEffectiveDate
*************************************************************************/
UPDATE	DO
SET		[CurrentBenefitEffectiveDate] = [dbo].[mapMaxDate](
															CAST([CurrentBenefitEffectiveDate] AS datetime),
															CAST([InitialBenefitEffectiveDate] AS datetime)
															)
FROM	DataOutFBOHolmanC06CeridianFSAWeeklyPart AS DO
WHERE	[mapJobsID] = @intJobsID

/*************************************************************************
BUSINESS RULE
*************************************************************************/

SET @varLogMsg = 'Business Rules'

SET	@varTableName = 'DataOutFBOHolmanC06CeridianFSAWeeklyPart'

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'DataAsOfDate', 				112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'ActivePlanYear', 				112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'EmployeeTerminationDate', 		112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'InitialBenefitEffectiveDate', 	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'CurrentBenefitEffectiveDate', 	112
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'BenefitTerminationDate', 		112


EXEC [dbo].[sp_br_ReplaceField]	@intEmployersID, @intJobsID, @varTableName, 'SocialSecurityNumber', 			'-', ''
EXEC [dbo].[sp_br_ReplaceField]	@intEmployersID, @intJobsID, @varTableName, 'Zip', 								'-', ''


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/*************************************************************************
		ActivePlanYear
*************************************************************************/
UPDATE	DO
SET		[ActivePlanYear] = SUBSTRING([ActivePlanYear], 3, 2)
FROM	DataOutFBOHolmanC06CeridianFSAWeeklyPart AS DO
WHERE	[mapJobsID] = @intJobsID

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
				Set Coverage End Date for termed records
		**********************************************************************************************/
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
		SET	@varTableName = 'DataOutFBOHolmanC06CeridianFSAWeeklyPart'

		EXEC dbo.sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
										@intJobsID 				= @intJobsID,
										@varTableName			= @varTableName,
										@varActionFlag			= 'T',
										@varDOFieldName			= 'BenefitTerminationDate',
										@intCoverageDate		= 1,
										@varCampusVersionTable	= '50',
										@varDateMinus1Day		= 'CoverageBeginDate',
										@varProductEmployerKey	= '19',
										@varDateForNulls		= @varValue,
										@intConvertDateFormat	= 112,
										@TermOnly				= 1,
										@intUseEmployerKey		= 1


		EXEC dbo.sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
										@intJobsID 				= @intJobsID,
										@varTableName			= @varTableName,
										@varActionFlag			= 'T',
										@varDOFieldName			= 'BenefitTerminationDate',
										@intCoverageDate		= 1,
										@varCampusVersionTable	= '50',
										@varDateMinus1Day		= 'CoverageBeginDate',
										@varProductEmployerKey	= '20',
										@varDateForNulls		= @varValue,
										@intConvertDateFormat	= 112,
										@TermOnly				= 1,
										@intUseEmployerKey		= 1


		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'BenefitTerminationDate', 	112


		/**********************************************************************************************	
				TNB 20040527
				2. If a person elects opt-out, then they should have "T" for the field Benefit Eligibility Code (pos 388) also. 
				We are pulling non opt out. So termination record is opt out.
		**********************************************************************************************/
		UPDATE	DO
		SET		[BenefitEligibilityCode] = 'T'
		FROM	DataOutFBOHolmanC06CeridianFSAWeeklyPart AS DO
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		ISNULL(DO.[ActionFlag], '') LIKE 'T%'


		/**********************************************************************************************	
				Only send termination record once
		**********************************************************************************************/
		UPDATE	DO
		SET		[ErrorFlag] = 1
		FROM	DataOutFBOHolmanC06CeridianFSAWeeklyPart AS DO
				INNER JOIN ArchiveDataOutFBOHolmanC06CeridianFSAWeeklyPart AS ADO
					ON 	ADO.[MapperID] 								= 	DO.[MapperID]
					AND ISNULL(ADO.[ProductBAFFCode], '') 			= 	ISNULL(DO.[ProductBAFFCode], '')
					AND	ISDATE(ADO.[BenefitTerminationDate]) 		= 	1
					AND	ISNULL(ADO.[BenefitTerminationDate], '') 	= 	ISNULL(DO.[BenefitTerminationDate], '')
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		ISDATE(DO.[BenefitTerminationDate]) = 1



		/**********************************************************************************************	
				Holman-C10 Ceridian FSA: Are old addresses being sent on termination records?
		**********************************************************************************************/
		UPDATE	DO
		SET		[LocationID]			=	EL.[EmployerKey],
--				[DataAsOfDate]			=	PAY.[EmployerKey],
				[DataAsOfDate]			=	CONVERT(varchar, PROD.[ProductPlanStartDate], 112),
				[ActivePlanYear]		=	CONVERT(varchar, PROD.[ProductPlanStartDate], 112),
				[SocialSecurityNumber]	=	P.[SSN],
				[LastName]				=	P.[LastName],
				[FirstName]				=	P.[FirstName],
				[MiddleInitial]			=	P.[MiddleName],
				[StreetAddress]			=	P.[Address],
				[AddressSupplement]		=	P.[Address2],
				[City]					=	P.[City],
				[State]					=	P.[State],
				[Zip]					=	P.[Zip]
		FROm	DataOutFBOHolmanC06CeridianFSAWeeklyPart AS DO
				INNER JOIN Persons50 AS P				ON	P.[mapJobsID]				=	DO.[mapJobsID]
														AND	P.[MapperID]				=	DO.[MapperID]
				INNER JOIN camEmployersLocation AS EL	ON 	EL.[EmployersID]			=	P.[EmployersID]
														AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
				INNER JOIN camPayCycle AS PAY			ON 	PAY.PayCycleID 				= 	P.PayCycleID
				INNER JOIN camProducts AS PROD			ON 	PROD.EmployersID 			= 	P.EmployersID
														AND	PROD.[EmployerKey]			IN	('19', '20')
														AND	PROD.[EmployerKey]			=	DO.[ProductBAFFCode]
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		ISNULL(DO.[ActionFlag], '') LIKE 'T%'


		/*************************************************************************
				Remove '0' from Zip extension
		*************************************************************************/
		UPDATE	DO
		SET		[Zip] = LEFT([Zip], 5)
		FROM	DataOutFBOHolmanC06CeridianFSAWeeklyPart AS DO
		WHERE	[mapJobsID] = @intJobsID
		AND		LEN(LTRIM(RTRIM([Zip]))) = 10
		AND		RIGHT((LTRIM(RTRIM([Zip]))), 4) = '0000'


		/*************************************************************************
		CONVERSION
		*************************************************************************/
		EXEC sp_Conversion_ForJobTables				@intEmployersID, 
													@intJobsID


		/*************************************************************************
				DataAsOfDate

				Richard W Collins	12/03/2004
				Added Job Registry Key to logic to seperate OE file logic from
				CY file logic

				If the job contains the job registry key OE_Flag_DateAsOfDate
				use the value passed in to override the CY logic for this value
		*************************************************************************/
		DECLARE @varOEFlag varchar(60)

		EXEC	sp_mapGetDBRegValue @intEmployersID, 
									@intJobsID, 
									'OE_Flag_DateAsOfDate',  	
									@varOEFlag OUTPUT

		SET @varOEFlag = IsNull(@varOEFlag, '') 

		DECLARE @dteForSP	smalldatetime

		IF @varOEFlag <> ''
/*
			BEGIN
				-- No OE Flag set, use CY logic
				SELECT 	TOP 1 
						@dteForSP = PayrollSnapDate 
				FROM 	camPayCalendar CAL
						INNER JOIN camPayCycle CYC ON CAL.PayCycleID = CYC.PayCycleID
				WHERE 	CYC.EmployerKey = '50'
				AND		CAL.PayrollFeedDate <= GetDate()
				ORDER BY 
						PayrollFeedDate DESC

				UPDATE	DO
				SET		[DataAsOfDate] = DATEADD(d, CAST([DataAsOfDate] AS int) * -1, @dteForSP)
				FROM	DataOutFBOHolmanC06CeridianFSAWeeklyPart AS DO
				WHERE	[mapJobsID] = @intJobsID
			END
		ELSE
*/
			BEGIN
				-- 	OE Flag set, use value as the DateAsOfDate
				UPDATE	DO
				SET		[DataAsOfDate] = @varOEFlag
				FROM	DataOutFBOHolmanC06CeridianFSAWeeklyPart AS DO
				WHERE	[mapJobsID] = @intJobsID
			END


		/*************************************************************************
		BUSINESS RULE
		*************************************************************************/
		SET	@varTableName = 'DataOutFBOHolmanC06CeridianFSAWeeklyPart'

		EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, @varTableName, 'DataAsOfDate', 		112


		EXEC [dbo].[sp_br_ReplaceField]	@intEmployersID, @intJobsID, @varTableName, 'SocialSecurityNumber', '-', ''
		EXEC [dbo].[sp_br_ReplaceField]	@intEmployersID, @intJobsID, @varTableName, 'Zip', 					'-', ''


		/*************************************************************************
				ActivePlanYear
		*************************************************************************/
		UPDATE	DO
		SET		[ActivePlanYear] = RIGHT(YEAR(PROD.[ProductPlanStartDate]), 2)
		FROM	DataOutFBOHolmanC06CeridianFSAWeeklyPart AS DO
				INNER JOIN camEmployers AS E	ON	E.[EmployerKey] 	= 	CAST(DO.[mapEmployersID] AS varchar)
				INNER JOIN camProducts AS PROD 	ON	PROD.[EmployerKey]	IN	('19', '20')
												AND	PROD.[EmployerKey]	=	DO.[ProductBAFFCode]
		WHERE	DO.[mapJobsID] = @intJobsID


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

--Delete the Old Header
DELETE 
FROM 	DataOutFBOHolmanC06CeridianFSAWeeklyHeader 
WHERE 	[mapJobsID] = @intJobsID
	

--Insert the New Header
INSERT 	INTO DataOutFBOHolmanC06CeridianFSAWeeklyHeader 
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[RecordType],
		[FileCreationDate],
		[TypeOfService],
		[GroupNumber],
		[EmployerName]
		)
VALUES
		(
		@intEmployersID,
		@intJobsID,
		@intLogLoadID,
		'HDR',
		CONVERT(varchar, GETDATE(), 112) + CONVERT(varchar, GETDATE(), 108),
		'FSA',
		'061495',
		'HOLMAN ENTERPRISES'
		)


EXEC [dbo].[sp_br_ReplaceField]	@intEmployersID, @intJobsID, 'DataOutFBOHolmanC06CeridianFSAWeeklyHeader', 'FileCreationDate',	':', ''


/**********************
*****	Trailer  ******
**********************/
--Delete the Old Trailer
DELETE 
FROM 	DataOutFBOHolmanC06CeridianFSAWeeklyTrailer 
WHERE 	[mapJobsID] = @intJobsID


--Get Counts of the Records
/*
SELECT 	@intHCRA = ISNULL(Count(*), 0)
FROM 	DataOutFBOHolmanC06CeridianFSAWeeklyPart
WHERE 	[mapJobsID] = @intJobsID
AND 	[ErrorFlag] IS NULL 
AND		[ProductBAFFCode] = '19'

	
SELECT 	@intDCRA = ISNULL(Count(*), 0)
FROM 	DataOutFBOHolmanC06CeridianFSAWeeklyPart
WHERE 	[mapJobsID] = @intJobsID
AND 	[ErrorFlag] IS NULL 
AND		[ProductBAFFCode] = '20'
*/

--Get Sum of AnnualEmployeePreTaxGoalAmount
/*
SELECT 	@decHCRASum = SUM(CAST([AnnualEmployeePreTaxGoalAmount] AS decimal(18, 2)))
FROM 	DataOutFBOHolmanC06CeridianFSAWeeklyPart
WHERE 	[mapJobsID] = @intJobsID
AND 	[ErrorFlag] IS NULL 
AND		[ProductBAFFCode] = '19'

	
SELECT 	@decDCRASum = SUM(CAST([AnnualEmployeePreTaxGoalAmount] AS decimal(18, 2)))
FROM 	DataOutFBOHolmanC06CeridianFSAWeeklyPart
WHERE 	[mapJobsID] = @intJobsID
AND 	[ErrorFlag] IS NULL 
AND		[ProductBAFFCode] = '20'
*/

--Get ActivePlanYear
SELECT	@varActivePlanYear19 = SUBSTRING(CONVERT(varchar, [ProductPlanStartDate], 112), 3, 2)
FROM	camProducts
WHERE	[EmployerKey] = '19'


SELECT	@varActivePlanYear20 = SUBSTRING(CONVERT(varchar, [ProductPlanStartDate], 112), 3, 2)
FROM	camProducts
WHERE	[EmployerKey] = '20'


DECLARE Csr CURSOR FAST_FORWARD FOR
SELECT 	
		ProductBaffCode,
		DivisionCode, 
		DataAsOfDate,
		ISNULL(Count(*), 0) AS 'RecordCount',
		SUM(CAST([AnnualEmployeePreTaxGoalAmount] AS decimal(18, 2))) AS 'AnnualEmployeePreTaxGoalAmount'
FROM 	DataOutFBOHolmanC06CeridianFSAWeeklyPart
WHERE 	[mapJobsID] = @intJobsID
AND 	[ErrorFlag] IS NULL
GROUP BY
		ProductBaffCode,
		DivisionCode,
		DataAsOfDate

DECLARE
    @vcProductBaffCode				varchar(30),
    @vcDivisionCode					varchar(3),
	@vcDataAsOfDate					varchar(25),
    @iRecordCount					int,
    @AnnualEmployeePreTaxGoalAmount	decimal(18, 2),
    @PlanElectionCode				char(4)

SET NOCOUNT ON

OPEN Csr

FETCH NEXT FROM Csr INTO @vcProductBaffCode, @vcDivisionCode, @vcDataAsOfDate, @iRecordCount, @AnnualEmployeePreTaxGoalAmount

WHILE (@@fetch_status <> -1)
BEGIN

    IF (@@FETCH_STATUS <> -2)

    BEGIN
    	IF @vcProductBaffCode = '19'
    		SET @PlanElectionCode = 'HCRA'
    	ELSE
    		SET @PlanElectionCode = 'DCRA'

		--Insert the new Trailer
		INSERT INTO DataOutFBOHolmanC06CeridianFSAWeeklyTrailer 
				(
				[mapEmployersID],
				[mapJobsID],
				[mapFileLoadLogID],
				[FileTypeIdentifier],
				[DataType],
				[DataAsOfDate],
				[GroupNumber],
				[DivisionCode],
				[ActivePlanYear],
				[PlanElectionCode],
				[ItemCount],
				[AnnualEmployeePreTaxGoalAmount]
				)
		VALUES
				(
				@intEmployersID,
				@intJobsID,
				@intLogLoadID,
				'EDT',
				'TT',
				@vcDataAsOfDate,
				'061495',
				@vcDivisionCode,
				@varActivePlanYear19,
				@PlanElectionCode,
				CAST(@iRecordCount AS varchar),
				LEFT(CAST(@AnnualEmployeePreTaxGoalAmount AS varchar), 12)
				)
    END

	FETCH NEXT FROM Csr INTO @vcProductBaffCode, @vcDivisionCode, @vcDataAsOfDate, @iRecordCount, @AnnualEmployeePreTaxGoalAmount
    
END

CLOSE Csr
DEALLOCATE Csr


--Insert the new Trailer
/*
INSERT INTO DataOutFBOHolmanC06CeridianFSAWeeklyTrailer 
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[FileTypeIdentifier],
		[DataType],
		[DataAsOfDate],
		[GroupNumber],
		[DivisionCode],
		[ActivePlanYear],
		[PlanElectionCode],
		[ItemCount],
		[AnnualEmployeePreTaxGoalAmount]
		)
VALUES
		(
		@intEmployersID,
		@intJobsID,
		@intLogLoadID,
		'EDT',
		'TT',
		@dteForSP,
		'061495',
		'001',
		@varActivePlanYear19,
		'HCRA',
		CAST(@intHCRA AS varchar),
		LEFT(CAST(@decHCRASum AS varchar), 12)
		)


INSERT INTO DataOutFBOHolmanC06CeridianFSAWeeklyTrailer 
		(
		[mapEmployersID],
		[mapJobsID],
		[mapFileLoadLogID],
		[FileTypeIdentifier],
		[DataType],
		[DataAsOfDate],
		[GroupNumber],
		[DivisionCode],
		[ActivePlanYear],
		[PlanElectionCode],
		[ItemCount],
		[AnnualEmployeePreTaxGoalAmount]
		)
VALUES
		(
		@intEmployersID,
		@intJobsID,
		@intLogLoadID,
		'EDT',
		'TT',
		@dteForSP,
		'061495',
		'001',
		@varActivePlanYear20,
		'DCRA',
		CAST(@intDCRA AS varchar),
		LEFT(CAST(@decDCRASum AS varchar), 12)
		)

*/

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutFBOHolmanC06CeridianFSAWeeklyTrailer', 'DataAsOfDate', 112

EXEC [dbo].[sp_br_ReplaceField]	@intEmployersID, @intJobsID, 'DataOutFBOHolmanC06CeridianFSAWeeklyPart', 	'AnnualEmployeePreTaxGoalAmount',	'.', ''
EXEC [dbo].[sp_br_ReplaceField]	@intEmployersID, @intJobsID, 'DataOutFBOHolmanC06CeridianFSAWeeklyTrailer', 'AnnualEmployeePreTaxGoalAmount',	'.', ''



SET @varLogMsg = 'HEADER / TRAILER'	



IF @@ERROR != 0 
			BEGIN
				SET		@intError = 10
				GOTO 	ERRORHANDLER
		END
	

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


--Set all to UpperCase
EXEC sp_br_JobApplyFunctionToFields	@intEmployersID, @intJobsID, 'UPPER'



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
