CREATE PROCEDURE stage.sp_TCS_TrackChanges_Friedkin_T01  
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
Purpose : This Proc will run TCS track change logic for the Friedkin T01 file  
  
Inputs  :	EmployersID  
			JobID  
			LoadLogID  
			TestMode  
			AuditMode  
			TrackChanges  
    
Returns :   None  
  
Authors :	Bobby Viall		  TD #3785	03/18/2010
  
History:   
  
Notes:    
  
Sample:  
  
DECLARE @intEmployersID  int  
DECLARE @intJobsID   int  
DECLARE @intLogLoadID  int  
DECLARE @intTestMode  int  
DECLARE @intAuditMode  int  
DECLARE @intTrackChanges int  
  
SET  @intEmployersID	= 80  
SET  @intJobsID			= 1378  
SET  @intLogLoadID		= -1  
SET  @intTestMode		= 1  
SET  @intAuditMode		= 0  
SET  @intTrackChanges	= 0  
  
  
EXEC  [dbo].[sp_TCS_TrackChanges_Friedkin_T01] @intEmployersID,   
              @intJobsID,  
              @intLogLoadID,  
              @intTestMode,  
              @intAuditMode,  
              @intTrackChanges  
*******************************************************************/  
  
DECLARE @intError				int  
DECLARE @varMessage				varchar(255)  
DECLARE @varSPName				varchar(50)  
DECLARE @varStoredProc			varchar(200)  
DECLARE @varLogMsg				varchar(200)  
  
DECLARE @varParamList			varchar (200)  
DECLARE @varLog					varchar(255)  
DECLARE @varInterfaceSPName		varchar(50)  
DECLARE @varLogComment			varchar(255)  
  
  
  
/*  
 DECLARE @intEmployersID  int  
 DECLARE @intJobsID   int  
 DECLARE @intLogLoadID  int  
 DECLARE @intTestMode  int  
 DECLARE @intAuditMode  int  
 DECLARE @intTrackChanges int  
  
 SET  @intEmployersID	= 80  
 SET  @intJobsID		= 1378  
 SET  @intLogLoadID		= -1  
 SET  @intTestMode		= 1  
 SET  @intAuditMode		= 0  
 SET  @intTrackChanges	= 0  
*/  
  
  
SET NOCOUNT ON  
  
SET @varStoredProc = 'sp_TCS_TrackChanges_Friedkin_T01' 


/********************************************************************************************  
   Update Coverage Termination Date Logic
********************************************************************************************/   
SET @varLogMsg = 'TCS Update STD Coverage Termination Date Logic'

UPDATE	DO  
SET		[CoverageTerminationDate]   =	CASE
											WHEN EL.[EmployerKey]		IN ('425','426','427')	THEN DATEADD(day, -1, P.[LocationChangeDate])
											WHEN P.[eePersonStatusID]	= 1						THEN P.[TerminationDate]
											WHEN P.[eePersonStatusID]	= 2						THEN P.[DeathDate]
										END
FROM	DataOutTCSCoverage AS DO  
INNER JOIN Persons66 P  
	ON	DO.[mapJobsID]				= P.[mapJobsID]  
	AND DO.[PersonsID]				= P.[PersonsID]
INNER JOIN camEmployersLocation EL
	ON	P.[EmployersLocationID]		= EL.[EmployersLocationID]
WHERE	DO.[mapJobsID]				= @intJobsID  
	AND	DO.[ActionFlag]				= 'T'
	AND	DO.[ProductBAFFCode]		= 'STD'
	
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
	
	   
SET @varLogMsg = 'TCS Update LTD Coverage Termination Date Logic'

UPDATE	DO  
SET		[CoverageTerminationDate]   =	CASE
											WHEN P.[eePersonStatusID] = 1	THEN P.[TerminationDate]
											WHEN P.[eePersonStatusID] = 2	THEN P.[DeathDate]
										END
FROM	DataOutTCSCoverage AS DO  
INNER JOIN Persons66 P  
	ON	DO.[mapJobsID]				= P.[mapJobsID]  
	AND DO.[PersonsID]				= P.[PersonsID]
WHERE	DO.[mapJobsID]				= @intJobsID  
	AND	DO.[ActionFlag]				= 'T'
	AND	DO.[ProductBAFFCode]		= 'LTD'
	
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

/********************************************************************************************  
   END Coverage Termination Date Logic
********************************************************************************************/ 
  

/********************************************************************************************  
   Error out Records in all tables if the person is in error in DataOutTCSDemo table
********************************************************************************************/   

 UPDATE DOD
 SET  [ErrorFlag]  =  '97'  
 FROM DataOutTCSCoverage AS DOD 
 		LEFT JOIN DataOutTCSDemo DO 
 			ON 	DO.PersonsID = DOD.PersonsID
 			AND DO.[ErrorFlag] IS NULL
 WHERE 	DOD.[mapJobsID] = @intJobsID  
 AND   	DO.[PersonsID] IS NULL
 AND	DOD.[ErrorFlag] IS NULL

 UPDATE DOD
 SET  [ErrorFlag]  =  '97'  
 FROM DataOutTCSDeduction AS DOD 
 		LEFT JOIN DataOutTCSDemo DO 
 			ON 	DO.PersonsID = DOD.PersonsID
 			AND DO.[ErrorFlag] IS NULL
 WHERE 	DOD.[mapJobsID] = @intJobsID  
 AND   	DO.[PersonsID] IS NULL
 AND	DOD.[ErrorFlag] IS NULL

 UPDATE DOD
 SET  [ErrorFlag]  =  '97'  
 FROM DataOutTCSFMLA1 AS DOD 
 		LEFT JOIN DataOutTCSDemo DO 
 			ON 	DO.PersonsID = DOD.PersonsID
 			AND DO.[ErrorFlag] IS NULL
 WHERE 	DOD.[mapJobsID] = @intJobsID  
 AND   	DO.[PersonsID] IS NULL
 AND	DOD.[ErrorFlag] IS NULL

 UPDATE DOD
 SET  [ErrorFlag]  =  '97'  
 FROM DataOutTCSFMLA2 AS DOD 
 		LEFT JOIN DataOutTCSDemo DO 
 			ON 	DO.PersonsID = DOD.PersonsID
 			AND DO.[ErrorFlag] IS NULL
 WHERE 	DOD.[mapJobsID] = @intJobsID  
 AND   	DO.[PersonsID] IS NULL
 AND	DOD.[ErrorFlag] IS NULL

 	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    

/********************************************************************************************  
  
   END Elimination Date Logic  
     
********************************************************************************************/   
  
  
/********************************************************************************************  
 Change Date Format   
********************************************************************************************/  
  
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutTCSDemo',		'EmploymentTerminationDate',	101,  0  
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutTCSCoverage', 'CoverageTerminationDate',		101,  0  
  
      
  
   
SET NOCOUNT OFF  
  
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
	SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')  
   
 /*************************************************************************  
  Log Error and Conclude Job Logging to mapDataProcessorMonitor  
 *************************************************************************/  
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0  
   
   
 RAISERROR(@varMessage, 16, 1)  
  
 RETURN 

go
dba.stagetodbo
go
