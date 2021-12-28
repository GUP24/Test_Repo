CREATE  PROCEDURE stage.sp_TrackChanges_FBO_Holman_C06_Ceridian_FSA_Weekly
								(	
									@intEmployersID		as int,
									@intJobsID 			as int,
									@intTestMode 		as int,
									@intFileLoadLogID	as int
								)

AS


/******************************************************************
Purpose :	This Proc will Track the Changes for Euro C04 FSA Mediplan file


Inputs  :   EmployersID
			JobID
		
Returns :   None

Authors	:	Thuy Bui				03/30/2004

History:	Thuy Bui				03/30/2004	Created

			Thuy Bui				05/27/2004	Modified
												2. If a person elects opt-out, then they should have "T" for the field Benefit Eligibility Code (pos 388) also. 

			Thuy Bui				12/16/2005	TD #778
												Holman-C10 Ceridian FSA: Are old addresses being sent on termination records?
Notes:		

Sample:

exec 	sp_TrackChanges_FBO_Holman_C06_Ceridian_FSA_Weekly	50, 494, 1, -1
*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(255)
DECLARE	@varSPName			varchar(50)

DECLARE @intBaseTranCount	int
DECLARE	@intRecordID 		int

DECLARE	@varTableName		varchar(255)

/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID			int
	DECLARE	@intTestMode		int
	DECLARE	@intFileLoadLogID	int

	SET @intEmployersID 		= 50
	SET @intJobsID 				= 494
	SET	@intTestMode			= 1
	SET	@intFileLoadLogID		= -1
*/

--Get the base TranCount
SET	@intBaseTranCount = @@TRANCOUNT


/*********************************************
		Flag the New Records with a N
*********************************************/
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
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	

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
		Log the Changes if we are not running in Test Mode
**********************************************************************************************/
EXEC sp_br_ArchiveDataOut	@intEmployersID, 
							@intJobsID,
							@intTestMode,
							@intLogHistory	= 1,
							@intLogErrorsToArchive = 1

IF @@ERROR != 0 
	BEGIN
		SET @intError = 2

		GOTO ERRORHANDLER
	END


/**********************************************************************************************	
		Holman-C10 Ceridian FSA: Are old addresses being sent on termination records?
**********************************************************************************************/
UPDATE	DO
SET		[LocationID]			=	EL.[EmployerKey],
		[DataAsOfDate]			=	PAY.[EmployerKey],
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

IF @varOEFlag = ''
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


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error There was a Problem executing sp_Change_Mark_New_Records stored procedure.'
			WHEN 2 THEN 'Error There was a Problem executing sp_br_ArchiveDataOut stored procedure.'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
