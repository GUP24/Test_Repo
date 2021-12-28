Create Procedure[STAGE].[sp_TCS_TrackChanges_Caseys_T01]  
        (    
          @intEmployersID  as int,     
          @intJobsID    as int,    
          @intLogLoadID  as int,    
          @intTestMode  as int,    
          @intAuditMode  as int,    
          @intTrackChanges  as int    
        )    
  
  
As Begin
  
  
/******************************************************************  
Purpose : This Proc will run TCS track change logic for the   
   Casey's General Store T01 file  
  
Inputs  :   EmployersID  
   JobID  
   LoadLogID  
   TestMode  
   AuditMode  
   TrackChanges  
    
Returns :   None  
  
Authors : Richard W Collins  TD #3520  07/01/2009  
  
History:   
  
Notes:    
  
Sample:  
  
DECLARE @intEmployersID  int  
DECLARE @intJobsID   int  
DECLARE @intLogLoadID  int  
DECLARE @intTestMode  int  
DECLARE @intAuditMode  int  
DECLARE @intTrackChanges int  
  
SET  @intEmployersID  = 133  
SET  @intJobsID    = 1312  
SET  @intLogLoadID   = -1  
SET  @intTestMode   = 1  
SET  @intAuditMode  = 0  
SET  @intTrackChanges = 0  
  
  
EXEC  [dbo].[sp_TCS_TrackChanges_Caseys_T01]   @intEmployersID,   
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
  
 SET  @intEmployersID  = 133  
 SET  @intJobsID    = 1312  
 SET  @intLogLoadID   = -1  
 SET  @intTestMode   = 1  
 SET  @intAuditMode  = 0  
 SET  @intTrackChanges = 0  
*/  
  
  
SET NOCOUNT ON  
  
SET @varStoredProc = 'sp_TCS_TrackChanges_Caseys_T01'  
  
/********************************************************************************************  
 Update Termination Date
********************************************************************************************/  
  
Update DO
	Set EmploymentTerminationDate = Convert (Char,Case
									When P.eePersonStatusID In (1,5,13) Then P.TerminationDate
									When P.eePersonStatusId In (2) Then P.DeathDate
									When P.eePersonStatusId In (3) Then P.RetirementDate
								   End,101)
From DataOutTCSDemo DO
Inner Join Persons66 P
	On P.mapJobsId = DO.mapJobsId
		And P.PersonsId = DO.PersonsId
Where DO.mapJobsId = @intJobsID
	And DO.ActionFlag = 'T'
	And P.[eePersonStatusID] IN (1,2,3,5,13)

Update DO
	Set CoverageTerminationDate = Convert (Char,Case
									When P.eePersonStatusID In (1,5,13) Then P.TerminationDate
									When P.eePersonStatusId In (2) Then P.DeathDate
									When P.eePersonStatusId In (3) Then P.RetirementDate
								   End,101)
From DataOutTCSCoverage DO
Inner Join Persons66 P
	On P.mapJobsId = DO.mapJobsId
		And P.PersonsId = DO.PersonsId
Where DO.mapJobsId = @intJobsID
	And DO.ActionFlag = 'T'
	And P.[eePersonStatusID] IN (1,2,3,5,13)  
  
/********************************************************************************************  
 Don't send FMLA1, FMLA22 or Deduction record for terms.
********************************************************************************************/  
  
Update DataOutTCSFMLA1
	Set ErrorFlag = '99'
Where	mapJobsID = @intJobsID
	and ActionFlag = 'T'

Update DataOutTCSFMLA2
	Set ErrorFlag = '99'
Where	mapJobsID = @intJobsID
	and ActionFlag = 'T'

Update DataOutTCSDeduction
	Set ErrorFlag = '99'
Where	mapJobsID = @intJobsID
	and ActionFlag = 'T'

/********************************************************************************************  
 Change Date Format   
********************************************************************************************/  
  
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutTCSDemo', 'EmploymentTerminationDate', 101,  0  
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutTCSCoverage', 'CoverageTerminationDate', 101,  0  
  
      
  
   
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
End

go
dba.stagetodbo
go
