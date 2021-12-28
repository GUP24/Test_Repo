CREATE PROCEDURE stage.sp_ESO_TrackChanges_CVS_Caremark_S22_Booklet_Mailer  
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
Purpose : This Proc will run Job ESO track change logic for the   
   CVS S22 Booklet Mailer  
  
Inputs  :   EmployersID  
   JobID  
   LoadLogID  
   TestMode  
   AuditMode  
   TrackChanges  
    
Returns :   None  
  
Authors : Anthony       04/27/2010 TD#3831 (BAEDI)   
  
History:   
  
Notes:    
  
Sample:  
  
DECLARE @intEmployersID  int  
DECLARE @intJobsID   int  
DECLARE @intLogLoadID  int  
DECLARE @intTestMode  int  
DECLARE @intAuditMode  int  
DECLARE @intTrackChanges int  
  
SET  @intEmployersID  = 131  
SET  @intJobsID    = 1390  
SET  @intLogLoadID   = -1  
SET  @intTestMode   = 1  
SET  @intAuditMode  = 0  
SET  @intTrackChanges = 0  
  
  
EXEC  [dbo].[sp_ESO_TrackChanges_CVS_Caremark_S22_Booklet_Mailer] @intEmployersID,   
                @intJobsID,  
                @intLogLoadID,  
                @intTestMode,  
                @intAuditMode,  
                @intTrackChanges  
*******************************************************************/  
  
DECLARE @intError    int  
DECLARE @varMessage    varchar(255)  
DECLARE @varSPName    varchar(50)  
DECLARE @varStoredProc   varchar(200)  
DECLARE @varLogMsg    varchar(200)  
  
DECLARE @varParamList   varchar (200)  
DECLARE @varLog     varchar(255)  
DECLARE @varInterfaceSPName  varchar(50)  
DECLARE @varLogComment   varchar(255)  
  
  
  
/*  
 DECLARE @intEmployersID  int  
 DECLARE @intJobsID   int  
 DECLARE @intLogLoadID  int  
 DECLARE @intTestMode  int  
 DECLARE @intAuditMode  int  
 DECLARE @intTrackChanges int  
  
 SET  @intEmployersID  = 131  
 SET  @intJobsID    = 1390  
 SET  @intLogLoadID   = -1  
 SET  @intTestMode   = 1  
 SET  @intAuditMode  = 0  
 SET  @intTrackChanges = 0  
*/  
  
  
SET NOCOUNT ON  
  
SET @varStoredProc = 'sp_ESO_TrackChanges_CVS_Caremark_S22_Booklet_Mailer'  
  
  
/**********************************************************************************************   
  Error out people not in 1,6,8,12,76,82 classes  
**********************************************************************************************/  
  
SET @varLogMsg = ' Error out people not in 1,6,8,12,76,82 classes'  
  
UPDATE DO  
SET  DO.[ErrorFlag] = '2'  
FROM DataOutESO DO  
WHERE DO.[mapJobsID] = @intJobsID  
AND  ISNULL(DO.[ErrorFlag],'') = ''  
AND  DO.[eeClassID] NOT IN (1,6,8,12,76,82 )  
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR                                           
  
/**********************************************************************************************   
  Error out people in OrgField1ID 10308 - NOT CA  
**********************************************************************************************/  
  
SET @varLogMsg = ' Error out people NOT in 10308 OrgField1ID'  
  
UPDATE DO  
SET  DO.[ErrorFlag] = '3'  
FROM DataOutESO DO  
  INNER JOIN PersonOrgValue50 AS POV  
   ON POV.[mapJobsID]    = DO.[mapJobsID]  
   AND POV.[PersonsID]    = DO.[PersonsID]  
   AND POV.[OrgField1ID]   !=  '10308'  
WHERE DO.[mapJobsID] = @intJobsID  
AND  ISNULL(DO.[ErrorFlag],'') = ''  
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR                                           
  
/*************************************************************************/  
  
SET NOCOUNT OFF  
  
RETURN  
  
  
ERRORHANDLER:  
 --Get the SP Name  
SELECT @varSPName = OBJECT_NAME(@@PROCID)


  
 -- Store the Error Message in the var  
 SELECT @varMessage =   
  CASE @intError  
   WHEN 10 THEN 'Error at ' + @varLogMsg  
   ELSE 'General Error at #' + Cast(@intError as varchar)    END  
  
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
