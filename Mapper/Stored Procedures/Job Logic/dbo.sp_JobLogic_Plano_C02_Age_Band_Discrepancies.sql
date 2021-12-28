CREATE PROCEDURE stage.sp_JobLogic_Plano_C02_Age_Band_Discrepancies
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
Purpose :	This Proc will run Job specific logic for the Proprietary data
			feed for Age band discrepancies for Plano ISD.
			
			Uses option level consolidation

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Gopala				04/26/2007		TD #2265

History:	Richard W Collins	05/11/2007		TD #2265
			Continued coding
			
			Richard W Collins	01/17/2008		TD #2822 (BAEDI) and ITG #70869
			Corrected refernece date to use the 1st of January of the current year
			instead of the Product Plan Start date for product 95
			
			Bobby Viall			03/24/2010		QC# 3803 (BAEDI) and ITG #125253
			Updated calls to CalcAge with CalcCorrectAge

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 98
SET		@intJobsID 			= 1043
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 1


EXEC 	[dbo].[sp_JobLogic_Plano_C02_Age_Band_Discrepancies]	@intEmployersID, 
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

	SET 	@intEmployersID		= 98
	SET		@intJobsID 			= 1043
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 1
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Plano_C02_Age_Band_Discrepancies'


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


DECLARE @dteReferenceDate as datetime
/*

TD #2822

SELECT 	@dteReferenceDate = [ProductPlanStartDate]
FROM	camProducts
WHERE	[EmployerKey] = '95'
*/

-- New logic for reference date
SELECT	@dteReferenceDate = cast('1/1/' + Cast(Year(getdate()) as varchar) as datetime)


-- End TD #2822 mods

UPDATE DO
SET		CorrectAgeBand = 
		CASE 
			WHEN dbo.CalcCorrectAge(P.DateOfBirth, @dteReferenceDate) < 30   THEN 'Age Under 30'
			WHEN dbo.CalcCorrectAge(P.DateOfBirth, @dteReferenceDate) >= 30
				AND
				 dbo.CalcCorrectAge(P.DateOfBirth, @dteReferenceDate) <= 34  THEN 'Age 30-34'

			WHEN dbo.CalcCorrectAge(P.DateOfBirth, @dteReferenceDate) >= 35
				AND
				 dbo.CalcCorrectAge(P.DateOfBirth, @dteReferenceDate) <= 39  THEN 'Age 35-39'

			WHEN dbo.CalcCorrectAge(P.DateOfBirth, @dteReferenceDate) >= 40
				AND
				 dbo.CalcCorrectAge(P.DateOfBirth, @dteReferenceDate) <= 44  THEN 'Age 40-44'
			WHEN dbo.CalcCorrectAge(P.DateOfBirth, @dteReferenceDate) >= 45
				AND
				 dbo.CalcCorrectAge(P.DateOfBirth, @dteReferenceDate) <= 49  THEN 'Age 45-49'
			WHEN dbo.CalcCorrectAge(P.DateOfBirth, @dteReferenceDate) >= 50
				AND
				 dbo.CalcCorrectAge(P.DateOfBirth, @dteReferenceDate) <= 54  THEN 'Age 50-54'
			WHEN dbo.CalcCorrectAge(P.DateOfBirth, @dteReferenceDate) >= 55
				AND
				 dbo.CalcCorrectAge(P.DateOfBirth, @dteReferenceDate) <= 59  THEN 'Age 55-59'
			WHEN dbo.CalcCorrectAge(P.DateOfBirth, @dteReferenceDate) >= 60	 THEN 'Age 60 and Over'
		END
FROM 	DataOutPlanoC02AgeBand DO
		INNER JOIN Persons50 AS P
			ON	P.[mapJobsID]				=	DO.[mapJobsID]
			AND	P.[PersonsID]				=	DO.[PersonsID]
		INNER JOIN camEmployersLocation AS EL
			ON 	EL.[EmployersID]			=	P.[EmployersID]
			AND	EL.[EmployersLocationID] 	= 	P.[EmployersLocationID]
		INNER JOIN PersonCoverage50 	AS PC
			ON 	PC.[EmployersID]			=	P.[EmployersID]
			AND	PC.[PersonsID] 				= 	P.[PersonsID]
		INNER JOIN camProducts 			AS PROD
			ON 	PROD.[EmployersID]			=	PC.[EmployersID]
			AND	PROD.[ProductsID] 			= 	PC.[ProductsID]
		INNER JOIN camOptions 			AS OPT
			ON 	OPT.[EmployersID]			=	PC.[EmployersID]
			AND	OPT.[ProductsID] 			= 	PC.[ProductsID]
			AND 	OPT.[OptionsID] 			= 	PC.[OptionsID]
		INNER JOIN camOptionsLevels OL
			ON	OL.[EmployersID]			=	PC.[EmployersID]
			AND	OL.[ProductsID]				=	PC.[ProductsID]
			AND	OL.[OptionsID]				=	PC.[OptionsID]
		INNER JOIN ConsolidatedPersLevelCoverageCampus PLC
			ON 	PLC.[EmployersID]			=	P.[EmployersID]
			AND	PLC.[PersonsCoverageID]			=	PC.[PersonsCoverageID]
			AND	PLC.[OptionsLevelsID]			=	OL.[OptionsLevelsID]
WHERE	P.[EmployersID] = @intEmployersID
AND		EL.[LocationFlag] = 0
AND		PROD.[EmployerKey] = '95'
AND		OPT.[EmployerKey] = '2'
AND		PC.[CoverageEndDate] IS NULL
AND		OL.[LevelFlag] = 1
AND		P.[eePersonStatusID] = 14




/*************************************************************************
	Error out any records with matching CorrectAgeBand and AgeBandSelected
*************************************************************************/

UPDATE	DO
SET		ErrorFlag = '1'
FROM	DataOutPlanoC02AgeBand DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		ISNULL(CorrectAgeBand,'') = ISNULL(AgeBandSelected,'')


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


EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPlanoC02AgeBand', 'CoverageBeginDate',101, 	0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutPlanoC02AgeBand', 'DOB',101, 	0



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
											@vcAdditionalClause	= '',
											@intAddBackTerm		= 0,
											@intAddBackChange	= 0



											
		IF @@ERROR != 0 
			BEGIN
				SET @intError = 10
				GOTO ERRORHANDLER
			END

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
