CREATE PROCEDURE stage.sp_ESO_TrackChanges_Crane_S21_GLTC_Mailer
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
Purpose :	This Proc will run Job ESO track change logic for the 
			Crane S21 GLTC ESO.

Inputs  :   EmployersID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Anthony Bowman		08/01/2008 TD#3064 (BAEDI) and ITG #xxxx

History:	Anthony Bowman		06/03/2009 TD#3470
								Modified to Send Terms Once

Notes:		

Sample:

DECLARE @intEmployersID  int  
DECLARE @intJobsID   int  
DECLARE @intLogLoadID  int  
DECLARE @intTestMode  int  
DECLARE @intAuditMode  int  
DECLARE @intTrackChanges int  
  
SET  @intEmployersID  = 107  
SET  @intJobsID    = 1230  
SET  @intLogLoadID   = -1  
SET  @intTestMode   = 1  
SET  @intAuditMode  = 0  
SET  @intTrackChanges = 0  
  
  
EXEC  [dbo].[sp_ESO_TrackChanges_Crane_S21_GLTC_Mailer] @intEmployersID,   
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
  
 SET  @intEmployersID  = 107  
 SET  @intJobsID    = 1230  
 SET  @intLogLoadID   = -1  
 SET  @intTestMode   = 1  
 SET  @intAuditMode  = 0  
 SET  @intTrackChanges = 0  
*/  
  
  
SET NOCOUNT ON  
  
SET @varStoredProc = 'sp_ESO_TrackChanges_Crane_S21_GLTC_Mailer'  
  
/********************************************************************************************  
  
   Termination Reason  Logic Section  
     
********************************************************************************************/   
  
  
  
  
 /*************************************************************************  
   Termination Reason to T for Termination  
 *************************************************************************/    
 SET @varLogMsg = 'Update Termination Reason to T for Termination'  
  
  UPDATE DO  
  SET  [TerminationReason]  =  'T'  
  FROM DataOutESO AS DO  
    INNER JOIN ArchiveDataOutESO ADO  
     ON DO.[mapJobsID]    = ADO.[mapJobsID]  
     AND DO.[PersonsID]    = ADO.[PersonsID]  
     AND ADO.[eePersonStatusID]   = 14  
    INNER JOIN Persons66 P  
     ON DO.[mapJobsID]    = P.[mapJobsID]  
     AND DO.[PersonsID]    = P.[PersonsID]  
     AND P.[eePersonStatusID]  = 1  
    INNER JOIN camClasses C  
     ON C.[eeClassID]    = P.[eeClassID]  
  WHERE DO.[mapJobsID]    = 1230  
  AND  C.[EmployerKey]    in ('01','02','03','04','05','06','07')  
  AND  DO.[ActionFlag]   = 'T'  
  EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR  
  
  
 /*************************************************************************  
   TODO - Add other Termination Reasons HERE  
 *************************************************************************/   
 SET @varLogMsg = 'Update Termination Reason to R for Retirement'  
  
  UPDATE DO  
  SET  [TerminationReason]  =  'R'  
  FROM DataOutESO AS DO  
    INNER JOIN ArchiveDataOutESO ADO  
     ON DO.[mapJobsID]    = ADO.[mapJobsID]  
     AND DO.[PersonsID]    = ADO.[PersonsID]  
     AND ADO.[eePersonStatusID]   = 14  
    INNER JOIN PersonOrgDateValue50 POD  
     ON POD.[mapJobsID]    = DO.[mapJobsID]  
     AND POD.[PersonsID]    = DO.[PersonsID]  
     AND POD.[OrgDate2]    IS NOT NULL  
    INNER JOIN Persons66 P  
     ON DO.[mapJobsID]    = P.[mapJobsID]  
     AND DO.[PersonsID]    = P.[PersonsID]  
     AND P.[eePersonStatusID]  = 1  
  WHERE DO.[mapJobsID]    = @intJobsID  
  AND  DO.[ActionFlag]   = 'T'  
   EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR  
  
  
 SET @varLogMsg = 'Update Termination Reason to I for Ineligible'  
  
   UPDATE DO  
   SET  [TerminationReason]  =  'I'  
   FROM DataOutESO AS DO  
     INNER JOIN ArchiveDataOutESO ADO  
      ON DO.[mapJobsID]    = ADO.[mapJobsID]  
      AND DO.[PersonsID]    = ADO.[PersonsID]  
     INNER JOIN Persons66 P  
      ON DO.[mapJobsID]    = P.[mapJobsID]  
      AND DO.[PersonsID]    = P.[PersonsID]  
      AND P.[eePersonStatusID]  = 14  
     INNER JOIN camClasses C  
      ON P.[eeClassID]    = C.[eeClassID]  
   WHERE DO.[mapJobsID]    = 1230  
   AND  C.[EmployerKey]  in('10','11')  
   AND  ADO.[BAFFClassID]  in ('01','02','03','04','05','06','07')  
   AND  DO.[ActionFlag]   = 'T'  
    EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR  
  
  
/********************************************************************************************  
  
   END  Termination Reason  Logic Section  
     
********************************************************************************************/   
  
  
  
/********************************************************************************************  
  
   Termination Date Logic  
     
********************************************************************************************/   
  
  
 /*************************************************************************  
   Termination Date - Termination  
 *************************************************************************/  
  
 SET @varLogMsg = 'Employee Termination Date - Event T - Termination'  
  
 UPDATE DO  
 SET  [TerminationDate]   =  P.[TerminationDate]  
 FROM DataOutESO AS DO  
   INNER JOIN Persons66 P  
    ON P.[mapJobsID]    = DO.[mapJobsID]  
    AND P.[PersonsID]    = DO.[PersonsID]  
 WHERE DO.[mapJobsID]  = @intJobsID  
 AND  DO.[TerminationReason] = 'T'  
  EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    
  
  
 /*************************************************************************  
   Termination Date - Retirement  
 *************************************************************************/  
  
 SET @varLogMsg = 'Employee Termination Date - Event R - Retirement'  
  
 UPDATE DO  
 SET  [TerminationDate]   =  POD.[OrgDate2]  
 FROM DataOutESO AS DO  
   INNER JOIN Persons66 P  
    ON P.[mapJobsID]    = DO.[mapJobsID]  
    AND P.[PersonsID]    = DO.[PersonsID]  
   INNER JOIN PersonOrgDateValue50 POD  
    ON POD.[mapJobsID]    = DO.[mapJobsID]  
    AND POD.[PersonsID]    = DO.[PersonsID]      
 WHERE DO.[mapJobsID]  = @intJobsID  
 AND  DO.[TerminationReason] = 'R'  
  EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    
  
   
  
 /*************************************************************************  
   Termination Date - Ineligible  
 *************************************************************************/  
  
 SET @varLogMsg = 'Employee Ineligibility Date - Event I - Ineligible'  
  
 UPDATE DO  
 SET  [TerminationDate]   =  P.[ClassDate]  
 FROM DataOutESO AS DO  
   INNER JOIN Persons66 P  
    ON P.[mapJobsID]    = DO.[mapJobsID]  
    AND P.[PersonsID]    = DO.[PersonsID]  
   INNER JOIN PersonOrgDateValue50 POD  
    ON POD.[mapJobsID]    = DO.[mapJobsID]  
    AND POD.[PersonsID]    = DO.[PersonsID]      
 WHERE DO.[mapJobsID]  = @intJobsID  
 AND  DO.[TerminationReason] = 'I'  
  EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    
  
  
  
/********************************************************************************************  
  
   END Termination Date Logic  TD #3470  
     
********************************************************************************************/   
  
Update DO  
SET ErrorFlag = '1'  
FROM DataOutESO AS DO   
  INNER JOIN ArchiveDataOutESO ADO  
   ON DO.PersonsID = ADO.PersonsID  
Where ADO.ActionFlag IN('T','I','R') and ADO.TerminationDate is NOT NULL  
  
/********************************************************************************************  
  Send Terms Once - TAB: TD #3470  
********************************************************************************************/  
  
Update DO  
SET ErrorFlag = '99'  
FROM DataOutESO AS DO   
  INNER JOIN ArchiveDataOutESO ADO  
   ON DO.PersonsID = ADO.PersonsID  
Where DO.ActionFlag IN('T') AND ADO.ActionFlag IN('T') AND DO.ErrorFlag is null  
  
  
/********************************************************************************************  
 Change Date Format   
********************************************************************************************/  
  
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutESO', 'TerminationDate', 101,  0  
  
      
   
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
