CREATE PROCEDURE stage.sp_JobLogic_MPG_P01_ADP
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
Purpose :	This Proc will run Job specific logic for the Proprietary data feed from **Campus** to **MPG ADP**

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Gopala				11/19/2009		Created 	TD #3672

History:	Gopala				01/06/2010		Modified	TD #3672
								Errored out Prod 3, opt <> 2,5 so they wont show on the file
			
Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 45
SET		@intJobsID 			= 1117
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_MPG_P01_ADP]	@intEmployersID, 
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

	SET 	@intEmployersID		= 135
	SET		@intJobsID 			= 1361
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_MPG_P01_ADP'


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
CONVERSION
*************************************************************************/
SET @varLogMsg = 'Conversions'

EXEC sp_Conversion_ForJobTables	@intEmployersID, 
								@intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 8
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/*************************************************************************
		Additional Conversion for Benefit Codes
*************************************************************************/

SET @varLogMsg = 'Benefit Codes 2nd pass' -- Including ClassID

UPDATE	DO
SET		[BenefitCode] = car.[BenefitCode]
FROM	DataOutEuroP01ADP AS DO
		INNER JOIN	carMPGP01ADP car
					ON	DO.ProductBAFFCode = car.ProductsID
					AND DO.OptionBAFFCode  = car.OptionsID
					AND DO.ClassID = car.ClassID
					AND DO.ClassID IS NOT NULL
WHERE	[mapJobsID] = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/*************************************************************************
		Additional Conversion for Coverage Codes - EE with Domestic Partners
*************************************************************************/

SET @varLogMsg = 'Coverage Codes for EE with Domestic Partners'

UPDATE	DO
SET		[CoverageCode] = CASE CoverageLevelBAFFCode
							WHEN '12' THEN '5'
							WHEN '51' THEN '5'
						END
FROM	DataOutEuroP01ADP AS DO
		INNER JOIN	Dependents50 DE
					ON	DO.mapJobsID = DE.mapJobsID
					AND	DO.PersonsID = DE.PersonsID
					AND DE.eeDependentRelationID = 8 --Domestic partner
		WHERE DO.[mapJobsID] = @intJobsID
		AND		DO.ProductBAFFCode IN ('1','2','3')
		AND		DO.CoverageLevelBAFFCode in ('12','51')

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/*************************************************************************
BUSINESS RULE
*************************************************************************/
SET @varLogMsg = 'Business rule'


/*************************************************************************
Update Pay period cost = 0 for ProductID 1,2,3,6 (TD #2533)
*************************************************************************/
SET @varLogMsg = 'Business rule - PayPeriodCost for Prod 1,2,3,6'

UPDATE	DO
SET		[PayPeriodCost] = '0.00'
FROM	DataOutEuroP01ADP AS DO 
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductBAFFCode] IN ('1','2','3','6')
/*
			INNER JOIN 	PersonCoverage50 PC
					ON 	DO.mapJobsID 		= 	PC.mapJobsID
					AND	DO.PersonsID		=	PC.PersonsID
			INNER JOIN	camProducts	PROD
					ON	PC.mapEmployersID 	=	PROD.EmployersID
					AND PC.ProductsID		=	PROD.ProductsID
					AND PROD.EmployerKey 	IN ('1','2','3')
WHERE	DO.[mapJobsID] = @intJobsID
*/
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

SET @varLogMsg = 'Business rule - date format'

EXEC sp_br_ReplaceField 		@intEmployersID, @intJobsID, 'DataOutEuroP01ADP', 'EmployeeTaxID', '-', '', 0
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroP01ADP', 'CoverageEffectiveDate', 101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'DataOutEuroP01ADP', 'AssignmentDate',	101


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/***********************************************************
UPDATE THE TERMINATION RECORDS
***********************************************************/
SET @varLogMsg = 'Update terminations'

IF @intTrackChanges = 1 
	BEGIN
		/*********************************************
		--Flag the New Records with a N
		*********************************************/

		EXEC sp_Change_Mark_New_Records		@intEmployersID, 
											@intJobsID, 
											@vcAdditionalClause	= 
												'
													AND A.[ProductBAFFCode] 	= 	B.[ProductBAFFCode]
												',
											@intAddBackTerm		= 0,
											@intAddBackChange	= 0


		IF @@ERROR != 0 
			BEGIN
				SET @intError = 9
				GOTO ERRORHANDLER
			END


		/**********************************************************************************************	
		--		Set Coverage End Date for termed records
		**********************************************************************************************/
/*
		DECLARE	@varValue	varchar(255)
		SET		@varValue = CAST(GETDATE() as varchar)
		
		EXEC sp_TC_StampTermDate	@intEmployersID 		= @intEmployersID, 
									@intJobsID 				= @intJobsID,
									@varTableName			= 'DataOutEuroP01ADP',
									@varActionFlag			= 'T',
									@varDOFieldName			= 'EffectiveEndDate',
									@intCoverageDate		= 1,
									@varCampusVersionTable	= '50',
									@varDateMinus1Day		= 'CoverageBeginDate',
									@varProductEmployerKey	= '18',
									@varDateForNulls		= @varValue,
									@intConvertDateFormat	= 113
*/

		/**********************************************************************************************	
				Do not send term more than once
		**********************************************************************************************/
/*
		EXEC sp_br_DoNotSendTerm	@intJobsID,
									@vcTableName	= 'DataOutEuroP01ADP',
									@vcColumnName	= 'EffectiveEndDate',
									@intTimeOrDays	= 1

		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg
*/

		/**********************************************************************************************	
		--				Modify CoverageCode for Terms added back
		**********************************************************************************************/
		SET @varLogMsg = 'Error out Products 6, 19 and 20 - '

		UPDATE	DO
		SET		[CoverageCode] = 'W'
		FROM	DataOutEuroP01ADP AS DO 
		WHERE	DO.[mapJobsID] = @intJobsID
		AND		DO.[ActionFlag] = 'T'
		EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

END

/**********************************************************************************************	
--				Error out Prod 1, Options not 2,4
**********************************************************************************************/
SET @varLogMsg = 'Error out Product 1 option not 2,4 '

UPDATE	DO
SET		[ErrorFlag] = 2
FROM	DataOutEuroP01ADP AS DO 
WHERE	DO.[mapJobsID] = @intJobsID
AND		(DO.ProductBAFFCode = '1' AND DO.OptionBAFFCode NOT IN ('2','4')) 

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/**********************************************************************************************	
--				Error out Prod 2, Options not 2,6
**********************************************************************************************/
SET @varLogMsg = 'Error out Product 3 option not 2,6'

UPDATE	DO
SET		[ErrorFlag] = 3
FROM	DataOutEuroP01ADP AS DO 
WHERE	DO.[mapJobsID] = @intJobsID
AND		(DO.ProductBAFFCode = '2' AND DO.OptionBAFFCode NOT IN ('2','6')) 

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/**********************************************************************************************	
--				Error out Prod 3, Options not 2,5
**********************************************************************************************/
SET @varLogMsg = 'Error out Product 3 option not 2,5 '

UPDATE	DO
SET		[ErrorFlag] = 4
FROM	DataOutEuroP01ADP AS DO 
WHERE	DO.[mapJobsID] = @intJobsID
AND		(DO.ProductBAFFCode = '3' AND DO.OptionBAFFCode NOT IN ('2','5')) 

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/**********************************************************************************************	
--				Log the Changes if we are not running in Test Mode
**********************************************************************************************/
/*
SET @varLogMsg = 'Log changes'

EXEC sp_br_ArchiveDataOut	@intEmployersID, 
							@intJobsID,
							@intTestMode,
							@intLogHistory			= 1,
							@intLogErrorsToArchive 	= 1
							
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg
*/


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
