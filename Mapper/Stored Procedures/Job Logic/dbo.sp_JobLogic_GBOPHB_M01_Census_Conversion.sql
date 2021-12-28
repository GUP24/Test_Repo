CREATE PROCEDURE [stage].[sp_JobLogic_GBOPHB_M01_Census_Conversion]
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
			data feed from FBO Holman to Caremark PCS

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Bobby Viall				03/20/2012

History	:	

*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)
DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)



SET NOCOUNT ON

SET @varStoredProc = 'sp_JobLogic_GBOPHB_M01_Census_Conversion'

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
	BUSINESS RULES
*************************************************************************/
SET @varLogMsg = 'Business Rules'

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'bSwiftImport_FromCampus', 'BenefitClassDate', 				101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'bSwiftImport_FromCampus', 'CompensationDate', 				101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'bSwiftImport_FromCampus', 'DateOfBirth', 						101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'bSwiftImport_FromCampus', 'HireDate',							101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'bSwiftImport_FromCampus', 'SeniorityDate', 					101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'bSwiftImport_FromCampus', 'AddressEffectiveDate',				101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'bSwiftImport_FromCampus', 'LOAStartDate', 					101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'bSwiftImport_FromCampus', 'LOAEndDate',	 					101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'bSwiftImport_FromCampus', 'EmploymentStatusEffectiveDate',	101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'bSwiftImport_FromCampus', 'TerminationDate',					101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'bSwiftImport_FromCampus', 'LocationEffectiveDate',			101


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
	DEPENDENT USER ID
*************************************************************************/
SET @varLogMsg = 'Update Dependent UserID'

UPDATE	DI
SET		DI.UserID		= CAST(DI.UserID AS varchar) + '00' + CAST(Deps.DepNum AS varchar)
FROM	bSwiftImport_FromCampus DI
INNER JOIN (SELECT	FC.mapRecordId, Rank() OVER (PARTITION BY FC.SubscriberID
												ORDER BY FC.SocialSecurityNumber
												) AS DepNum
			FROM	bSwiftImport_FromCampus FC
			WHERE	FC.mapJobsID	= @intJobsId
				AND	FC.mapErrorCode	IS NULL
				AND	FC.Relation		!= 'E'
			) AS Deps
	ON	DI.mapRecordID	= Deps.mapRecordID
WHERE	DI.Relation		!= 'E'


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
	BENEFIT CLASS Code
*************************************************************************/
SET @varLogMsg = 'Update BenefitClassCode'

UPDATE	bi
SET		bi.BenefitClassCode	= ml.MappingValue
FROM	bSwiftImport_FromCampus bi
INNER JOIN DataIOGenericMappingLookup ml
	ON	bi.mapJobsID		= ml.mapJobID
	AND	bi.LocationCode		= ml.Key1Value
	AND	bi.BenefitClassCode	= ml.Key2Value
WHERE	bi.mapJobsID		= @intJobsID

UPDATE	bi
SET		bi.BenefitClassCode	= ml.MappingValue
FROM	bSwiftImport_FromCampus bi
INNER JOIN DataIOGenericMappingLookup ml
	ON	bi.mapJobsID		= ml.mapJobID
	AND	ml.Key1Value		= '*'
	AND	bi.BenefitClassCode	= ml.Key2Value
WHERE	bi.mapJobsID		= @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg


/*************************************************************************
	TESTERYN FLAG
*************************************************************************/
SET @varLogMsg = 'TesterYN Flag'

SELECT	@intTestMode	= TestMode
FROM	mapJobsPrefs
WHERE	mapJobsID		= @intJobsID

UPDATE	bSwiftImport_FromCampus
SET		TesterYN		= @intTestMode
WHERE	mapJobsID		= @intJobsID


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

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