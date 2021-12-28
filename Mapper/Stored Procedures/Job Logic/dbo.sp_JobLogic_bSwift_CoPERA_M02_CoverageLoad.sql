CREATE PROCEDURE [stage].[sp_JobLogic_bSwift_CoPERA_M02_CoverageLoad]                      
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

History :	Bobby Viall   08/13/2012
				added logic for eePersonStatusID = 20
				added logic to error records with CampusOptionsID = 5062

Notes	:	
                      
*******************************************************************/                      
                      
DECLARE @intError		int                      
DECLARE @varMessage		varchar(255)                      
DECLARE @varSPName		varchar(50)                      
                      
DECLARE @varStoredProc	varchar(200)                      
DECLARE @varLogMsg		varchar(200)                      
                      
                      
SET NOCOUNT ON                      
                      
SET @varStoredProc = 'sp_JobLogic_bSwift_CoPERA_M02_CoverageLoad'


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
	eePersonStatusID = 20
*************************************************************************/
SET @varLogMsg = 'eePersonStatusID = 20'

UPDATE	ic
SET		TerminationDate				= ISNULL(CAST(pc.CoverageEndDate AS datetime),'12/31/9999')
FROM	bSwiftImportCoverage_FromCampus ic
INNER JOIN Persons66 p
	ON	ic.mapJobsID				= p.mapJobsID
	AND	ic.SocialSecurityNumber		= p.SSN
INNER JOIN PersonCoverage66 AS pc
	ON 	p.mapJobsID 				= pc.mapJobsID
	AND	p.PersonsID 				= pc.PersonsID
	AND	ic.CampusProductsID			= pc.ProductsID
WHERE	ic.mapJobsID				= @intJobsID
	AND ic.mapErrorCode				IS NULL
	AND	p.eePersonStatusID			= 20
	AND	ISNULL(CAST(pc.CoverageEndDate AS datetime),'12/31/9999') > GETDATE()

UPDATE	ic
SET		mapErrorCode				= '20'
FROM	bSwiftImportCoverage_FromCampus ic
INNER JOIN Persons66 p
	ON	ic.mapJobsID				= p.mapJobsID
	AND	ic.SocialSecurityNumber		= p.SSN
INNER JOIN PersonCoverage66 AS pc
	ON 	p.mapJobsID 				= pc.mapJobsID
	AND	p.PersonsID 				= pc.PersonsID
	AND	ic.CampusProductsID			= pc.ProductsID
WHERE	ic.mapJobsID				= @intJobsID
	AND ic.mapErrorCode				IS NULL
	AND	p.eePersonStatusID			= 20
	AND	pc.CoverageEndDate			< GETDATE()

IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg



/*************************************************************************
	Error records with CampusOptionsID = 5062
*************************************************************************/
SET @varLogMsg = 'TerminationDate'

UPDATE	bSwiftImportCoverage_FromCampus
SET		mapErrorCode	= '5062'
WHERE	mapJobsID		= @intJobsID
	AND	CampusOptionsID	= 5062
	AND mapErrorCode	IS NULL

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

EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'bSwiftImportCoverage_FromCampus', 'EffectiveDate', 				101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'bSwiftImportCoverage_FromCampus', 'TerminationDate', 				101
EXEC sp_br_ChangeDateFormat 	@intEmployersID, @intJobsID, 'bSwiftImportCoverage_FromCampus', 'CostTierEffectiveDate',		101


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
	Select @varSPName = OBJECT_NAME(@@PROCID)

	
                      
 -- Store the Error Message in the var                      
 SELECT @varMessage =                       
  CASE @intError                      
   WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'                      
   END                      
                      
 --This will Raise the Error with the SP Name :: Error Message Set Above                      
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                      
 RAISERROR(@varMessage, 16, 1)                      
                      
 RETURN 
