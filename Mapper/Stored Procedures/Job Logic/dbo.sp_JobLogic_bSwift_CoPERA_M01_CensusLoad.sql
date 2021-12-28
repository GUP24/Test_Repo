CREATE PROCEDURE stage.sp_JobLogic_bSwift_CoPERA_M01_CensusLoad                      
 (                        
  @intEmployersID   as int,                         
  @intJobsID      as int,                        
  @intLogLoadID    as int,                        
  @intTestMode    as int,                        
  @intAuditMode    as int,                        
  @intTrackChanges as int                        
 )                        
                      
AS                      
                      
/******************************************************************                      
Purpose : This proc will map BAFF EM data to the bSwift import spec                       
                      
Inputs  :	EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
                        
Returns :   None                      
                      
Authors :	Bobby Viall   05/29/2012                      
                      
History :    

Notes	:                      
                      
*******************************************************************/                      
                      
DECLARE @intError		int                      
DECLARE @varMessage		varchar(255)                      
DECLARE @varSPName		varchar(50)                      
                      
DECLARE @varStoredProc	varchar(200)                      
DECLARE @varLogMsg		varchar(200)                      
                      
                      
SET NOCOUNT ON                      
                      
SET @varStoredProc = 'sp_JobLogic_bSwift_CoPERA_M01_CensusLoad'                      
                      
DELETE                       
FROM	bSwiftImport                      
WHERE	mapJobID	= @intJobsID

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
	CONVERSION
*************************************************************************/
SET @varLogMsg = 'Update DemographicFields'

UPDATE	bi
SET		DemographicField1	= pc.PaidThroughDate
FROM	bSwiftImport_FromCampus bi
INNER JOIN	Persons66 p
	ON	bi.mapJobsID		= p.mapJobsID
	AND	bi.MemberID			= REPLACE(REPLACE(p.SSN,'-',''),',',' ')
INNER JOIN	PersonCoverage66 pc
	ON	pc.mapJobsID		= p.mapJobsID
	AND	pc.PersonsID		= p.PersonsID
	AND	pc.ProductsID		= 1245
WHERE	bi.mapJobsID		= @intJobsID

UPDATE	bi
SET		DemographicField2	= PC.PaidThroughDate
FROM	bSwiftImport_FromCampus bi
INNER JOIN	Persons66 p
	ON	bi.mapJobsID		= p.mapJobsID
	AND	bi.MemberID			= REPLACE(REPLACE(p.SSN,'-',''),',',' ')
INNER JOIN	PersonCoverage66 pc
	ON	pc.mapJobsID		= p.mapJobsID
	AND	pc.PersonsID		= p.PersonsID
	AND	pc.ProductsID		= 1250
WHERE	bi.mapJobsID		= @intJobsID

UPDATE	bi
SET		DemographicField3	= PC.PaidThroughDate
FROM	bSwiftImport_FromCampus bi
INNER JOIN	Persons66 p
	ON	bi.mapJobsID		= p.mapJobsID
	AND	bi.MemberID			= REPLACE(REPLACE(p.SSN,'-',''),',',' ')
INNER JOIN	PersonCoverage66 pc
	ON	pc.mapJobsID		= p.mapJobsID
	AND	pc.PersonsID		= p.PersonsID
	AND	pc.ProductsID		= 1251
WHERE	bi.mapJobsID		= @intJobsID

							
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
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'bSwiftImport_FromCampus', 'DateOfBirth', 						101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'bSwiftImport_FromCampus', 'HireDate',							101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'bSwiftImport_FromCampus', 'LocationEffectiveDate',			101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'bSwiftImport_FromCampus', 'DemographicField1',				101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'bSwiftImport_FromCampus', 'DemographicField2',				101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'bSwiftImport_FromCampus', 'DemographicField3',				101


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
   WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'                      
   END                      
                      
 --This will Raise the Error with the SP Name :: Error Message Set Above                      
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                      
 RAISERROR(@varMessage, 16, 1)                      
                      
 RETURN 

go
dba.stagetodbo
go
