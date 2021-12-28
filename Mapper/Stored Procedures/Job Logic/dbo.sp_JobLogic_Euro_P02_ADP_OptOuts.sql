CREATE PROCEDURE stage.sp_JobLogic_Euro_P02_ADP_OptOuts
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
Purpose :	This Proc will run Job specific logic for the Proprietary data feed from **Campus** to **Euro ADP Opt Outs**

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	G Finn Created
								Created a new P02 interface for Opt outs only

History:	
			

Notes:		

Sample:

DECLARE	@intEmployersID		int
DECLARE	@intJobsID			int
DECLARE	@intLogLoadID		int
DECLARE	@intTestMode		int
DECLARE	@intAuditMode		int
DECLARE	@intTrackChanges	int

SET 	@intEmployersID		= 45
SET		@intJobsID 			= 1451
SET		@intLogLoadID 		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0


EXEC 	[dbo].[sp_JobLogic_Euro_P02_ADP_OptOuts]	@intEmployersID, 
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

	SET 	@intEmployersID		= 45
	SET		@intJobsID 			= 1451
	SET		@intLogLoadID 		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_Euro_P02_ADP_OptOuts'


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

SET @varLogMsg = 'Benefit Codes 1st pass' -- Products and OrgField6 only

UPDATE	DO
SET		[BenefitCode] = car.[BenefitCode]
FROM	DataOutEuroP01ADP AS DO
		INNER JOIN	carEuroP02ADP car
					ON	DO.ProductBAFFCode = car.ProductsID
					AND ((DO.ClassID = car.ClassID AND car.ClassID IS NOT NULL) OR (car.ClassID IS NULL))
					AND ((DO.AdditionalInformation = car.OrgField6ID AND car.OrgField6ID IS NOT NULL) OR (car.OrgField6ID IS NULL))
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
SET		[CoverageCode] = 'W'
FROM	DataOutEuroP01ADP AS DO
		WHERE DO.[mapJobsID] = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/*************************************************************************
CLIENT SPECIFIC TABLES
Insert additional row if Dependent is Domestic Partner and use 
Coverage Code = 5 (Products 1, 2, 3 only)
*************************************************************************/
SET @varLogMsg = 'Insert Domestic Partner row'

INSERT	INTO DataOutEuroP01ADP
		(
				mapEmployersID,
				mapJobsID,
				mapFileLoadLogID,
				PersonsID,
				SubscriberMapperID,
				IsSubscriber,
				PersonsMapperID,
				DependentsMapperID,
				MapperID,
				EmployeeTaxID,
				LastName,
				FirstName,
				MiddleInitial,
				CoverageEffectiveDate,
				AssignmentDate,
				BenefitCode,
				CoverageCode,
				PayPeriodCost,
				PreTaxFlag,
				GoalAmount,
				CoverageAmount,
				PersonStatusID,
				ClassID,
				ProductBAFFCode,
				OptionBAFFCode,
				CoverageLevelBAFFCode,
				AdditionalInformation,
				CampusProductsID,
				CampusOptionsID,
				CampuseeCoverageLevelsID,
				ProcessOrder,
				IncludeInFile,
				ArchiveData,
				ErrorFlag,
				ActionFlag
		)
		(
		SELECT 				
				DO.mapEmployersID,
				DO.mapJobsID,
				DO.mapFileLoadLogID,
				DO.PersonsID,
				DO.SubscriberMapperID,
				DO.IsSubscriber,
				DO.PersonsMapperID,
				DO.DependentsMapperID,
				DO.MapperID,
				DO.EmployeeTaxID,
				DO.LastName,
				DO.FirstName,
				DO.MiddleInitial,
				DO.CoverageEffectiveDate,
				DO.AssignmentDate,
				DO.BenefitCode,
				'5',  -- Coverage code = 5 
				DO.PayPeriodCost,
				DO.PreTaxFlag,
				DO.GoalAmount,
				DO.CoverageAmount,
				PersonStatusID,
				ClassID,
				DO.ProductBAFFCode,
				DO.OptionBAFFCode,
				DO.CoverageLevelBAFFCode,
				DO.AdditionalInformation,
				DO.CampusProductsID,
				DO.CampusOptionsID,
				DO.CampuseeCoverageLevelsID,
				DO.ProcessOrder,
				DO.IncludeInFile,
				DO.ArchiveData,
				DO.ErrorFlag,
				DO.ActionFlag
		FROM DataOutEuroP01ADP DO
		INNER JOIN	Dependents50 DE
					ON	DO.mapJobsID = DE.mapJobsID
					AND	DO.PersonsID = DE.PersonsID
					AND     DE.eeDependentRelationID = 8 --Domestic partner
		WHERE DO.[mapJobsID] = @intJobsID
		AND		DO.ProductBAFFCode IN ('1','2','3')
		AND		DO.CoverageLevelBAFFCode <> '1'
		)
						
IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

SET @varLogMsg = 'Benefit Codes 9th pass' -- Products 1,2,3 for Domestic Partner Dependents and CoverageCode

UPDATE	DO
SET		[BenefitCode] = car.[BenefitCodeDependent]
FROM	DataOutEuroP01ADP AS DO
		INNER JOIN	carEuroP02ADP car
					ON	DO.ProductBAFFCode = car.ProductsID
					AND	DO.BenefitCode = car.BenefitCode
					AND DO.AdditionalInformation = car.OrgField6ID

WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductBAFFCode] IN ('1','2','3')
AND		DO.[CoverageCode]	= '5'

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
Update Pay period cost = 0 for ProductID 1,2,3,6 (TD #2533)
*************************************************************************/
SET @varLogMsg = 'Business rule - PayPeriodCost for Prod 1,2,3,6'

UPDATE	DO
SET		[PayPeriodCost] = '0.00'
FROM	DataOutEuroP01ADP AS DO 
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[ProductBAFFCode] IN ('1','2','3','6')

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
--				Error out Prod 6, Option 3, Prod 19, Opt 2 and Prod 20, Opt 2 (not sending)
**********************************************************************************************/
SET @varLogMsg = 'Error out Products 6, 19 and 20 - '

UPDATE	DO
SET		[ErrorFlag] = 2
FROM	DataOutEuroP01ADP AS DO 
WHERE	DO.[mapJobsID] = @intJobsID
AND		(	(DO.ProductBAFFCode = '6' AND DO.OptionBAFFCode = '3') OR
			(DO.ProductBAFFCode = '19' AND DO.OptionBAFFCode = '2') OR
			(DO.ProductBAFFCode = '20' AND DO.OptionBAFFCode = '2')
		)
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/**********************************************************************************************	
--				Error out Prod 1, Options 5-15
**********************************************************************************************/
SET @varLogMsg = 'Error out Product 1 option 5-15 '

UPDATE	DO
SET		[ErrorFlag] = 3
FROM	DataOutEuroP01ADP AS DO 
WHERE	DO.[mapJobsID] = @intJobsID
AND		(DO.ProductBAFFCode = '1' AND DO.OptionBAFFCode IN ('5','6','7','8','9','10','11','12','13','14','15')) 

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/**********************************************************************************************	
--			Error out Prod 1, 2, 3 Dependent record if no Dependent Benefit Code is present
**********************************************************************************************/
SET @varLogMsg = 'Error out Dependent Record with no Benefit Code '

UPDATE	DO
SET		[ErrorFlag] = 4
FROM	DataOutEuroP01ADP AS DO 
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.ProductBAFFCode IN ('1','2','3')
AND		DO.CoverageCode = '5'
AND		DO.BenefitCode is NULL

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/**********************************************************************************************	
--			Error out Prod 13, Opt 4 AD&D record (not sent)
**********************************************************************************************/
SET @varLogMsg = 'Error out AD&D record for Prod 13 '

UPDATE	DO
SET		[ErrorFlag] = 5
FROM	DataOutEuroP01ADP AS DO 
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.ProductBAFFCode IN ('13B')
AND		DO.OptionBAFFCode = '4'
AND		ISNULL(DO.BenefitCode,'') = ''

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

/**********************************************************************************************	
--			Error out Prod 6 opt 3, Prod 19 opt 2, Prod 20 opt 2
**********************************************************************************************/
SET @varLogMsg = 'Error out AD&D record for Prod 6,19,20 '

UPDATE	DO
SET		[ErrorFlag] = 6
FROM	DataOutEuroP01ADP AS DO 
WHERE	DO.[mapJobsID] = @intJobsID
AND		
	(
		(DO.ProductBAFFCode IN ('6') 	AND		DO.OptionBAFFCode = '3')	OR
		(DO.ProductBAFFCode IN ('19') 	AND		DO.OptionBAFFCode = '2')	OR
		(DO.ProductBAFFCode IN ('20') 	AND		DO.OptionBAFFCode = '2')
	)

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg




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
