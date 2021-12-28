CREATE PROCEDURE stage.sp_TCS_JobLogic_Asurion_T01          
 (            
  @intEmployersID   as int,             
  @intJobsID      as int,            
  @intLogLoadID    as int,            
  @intTestMode    as int,            
  @intAuditMode    as int,            
  @intTrackChanges as int            
 )            
          
AS Begin
          
/******************************************************************          
Purpose : This Proc will run job-specific logic for the TCS file processor          
          
Inputs  :   EmployersID          
   JobID          
   LoadLogID          
   TestMode          
   AuditMode          
   TrackChanges          
            
Returns :   None          
          
Authors : Sean Macklin 05-Dec-2012
          
History:           
          
Notes:            
          
Sample:          
          
DECLARE @intEmployersID  int          
DECLARE @intJobsID   int          
DECLARE @intLogLoadID  int          
DECLARE @intTestMode  int          
DECLARE @intAuditMode  int          
DECLARE @intTrackChanges int          
          
SET  @intEmployersID  = 20002          
SET  @intJobsID    = 1401          
SET  @intLogLoadID   = -1          
SET  @intTestMode   = 1          
SET  @intAuditMode  = 0          
SET  @intTrackChanges = 0          
          
          
EXEC  [dbo].[sp_TCS_JobLogic_Asurion_T01]    @intEmployersID,           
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
          
/*          
 DECLARE @intEmployersID  int          
 DECLARE @intJobsID   int          
 DECLARE @intLogLoadID  int          
 DECLARE @intTestMode  int          
 DECLARE @intAuditMode  int          
 DECLARE @intTrackChanges int          
          
 SET  @intEmployersID  = 20002          
 SET  @intJobsID    = 1401          
 SET  @intLogLoadID   = -1          
 SET  @intTestMode   = 1          
 SET  @intAuditMode  = 0          
 SET  @intTrackChanges = 0          
*/          
SET NOCOUNT ON          
          
SET @varStoredProc = 'sp_TCS_JobLogic_Asurion_T01'          
   
/*****************************************************************************              
 Update Division, PEG And Choice    
******************************************************************************/               
Set @varLogMsg = 'Update Division, PEG And Choice'    

Update DOCvg    
	Set Division = Case When Len (IsNull(DOCvg.Division,'')) < 4 Then '0999' Else DOCvg.Division End,
	PolicyEligibilityGroupClass = Case When Len (IsNull(DOCvg.PolicyEligibilityGroupClass,'')) < 3 Then '999' Else DOCvg.PolicyEligibilityGroupClass End,
	Choice = Case When Len (IsNull(DOCvg.Choice,'')) < 2 Then '01' Else DOCvg.Choice End
From DataOutTCSCoverage DOCvg    
Where DOCvg.mapJobsId = @intJobsID    

Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 

/*****************************************************************************              
 Update Reporting Group
******************************************************************************/               
Set @varLogMsg = 'Update Reporting Group'

Update DIFMLA2
	Set DIFMLA2.ReportingGroup = Right ('000000' + IsNull (DICovg.Division,'0999'),6)
From DataOutTCSFMLA2 DIFMLA2
Left Outer Join DataOutTCSCoverage DICovg
	On	DICovg.[mapJobsID]	= DIFMLA2.[mapJobsID]
	And	DICovg.[EmployeeID]	= DIFMLA2.[EmployeeID]
Where DIFMLA2.mapJobsId = @intJobsID    

Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

/*****************************************************************************              
 Set Defaults for EmployeePostTaxContribution
******************************************************************************/               
Set @varLogMsg = 'Set Defaults for EmployeePostTaxContribution'

Update Cov
Set EmployeePostTaxContribution = '000000'
From DataOutTCSCoverage Cov
Where Cov.mapJobsId = @intJobsID
	And Cov.Policy = '00224890'
	And Cov.Product = '0015'
	And Cov.Choice = '02'

Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

/*****************************************************************************              
 Set Defaults for Division
******************************************************************************/               
Set @varLogMsg = 'Set Defaults for Division'

Update Cov
Set Division = '0013'
From DataOutTCSCoverage Cov
Where Cov.mapJobsId = @intJobsID
	And Cov.Policy = '00224890'
	And Cov.Product = '0038'
	And Cov.Division In ('0024','0032','0036','0039')

Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

/*****************************************************************************              
 Set Defaults for Earnings
******************************************************************************/               
Set @varLogMsg = 'Set Defaults for Earnings'

Update Cov
Set Earnings = '00034000'
From DataOutTCSCoverage Cov
Where Cov.mapJobsId = @intJobsID
	And Cov.Policy = '00211310'
	And Cov.Product = '0008'

Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

/*****************************************************************************              
 Set Defaults for EmployeeHomePhone
******************************************************************************/               
Set @varLogMsg = 'Set Defaults for EmployeeHomePhone'

Update F1
Set EmployeeHomePhone = '9999999999'
From DataOutTCSFMLA1 F1
Where F1.mapJobsId = @intJobsID
	And (F1.EmployeeHomePhone Not Like '[0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]'
			Or
		 F1.EmployeeHomePhone Is Null
			Or
		 F1.EmployeeHomePhone = '1111111111'
			Or
		 F1.EmployeeHomePhone = '0000000000')

Exec sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

/*****************************************************************************          
 Remove NULL records        
******************************************************************************/           
SET @varLogMsg = 'Remove NULL Records'   

DELETE FROM DataOutTCSDemo
WHERE (EmployeeID IS NULL) 	
	AND( mapJobsID = @intJobsID )
	
DELETE FROM DataOutTCSCoverage
WHERE (EmployeeID IS NULL) 	
	AND( mapJobsID = @intJobsID )
	
DELETE FROM DataOutTCSDeduction
WHERE (EmployeeID IS NULL) 	
	AND( mapJobsID = @intJobsID )
	
DELETE FROM DataOutTCSFMLA1
WHERE (EmployeeID IS NULL) 	
	AND( mapJobsID = @intJobsID )
	
DELETE FROM DataOutTCSFMLA2
WHERE (EmployeeID IS NULL) 	
	AND( mapJobsID = @intJobsID )

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    

/*****************************************************************************              
 Update Trailer Record Counts    
******************************************************************************/          
         
SET @varLogMsg = 'Update Trailer Record Counts'       
EXEC sp_TCS_Update_TrailerCounts @intEmployersID, @intJobsID, @intLogLoadID     
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR     
               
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
