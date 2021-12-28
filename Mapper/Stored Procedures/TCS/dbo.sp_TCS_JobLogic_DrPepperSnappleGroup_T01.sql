CREATE PROCEDURE stage.sp_TCS_JobLogic_DrPepperSnappleGroup_T01 
 (                      
  @intEmployersID   as int,                       
  @intJobsID      as int,                      
  @intLogLoadID    as int,                      
  @intTestMode    as int,                      
  @intAuditMode   as int,                      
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
                    
Authors : Sean Macklin QC#98911 09/27/2010                    
                    
History: Sean Macklin QC#115157 31-Jan-2011          
       Modify mapping          
   Sean Macklin QC#115157 06-Mar-2012          
       Modify mapping          
               
       Gaye Finn - Modify Mapping QC#163575        
       P Killalea - Modify Mapping QC#183432    
Notes:                      
                    
Sample:                    
                    
DECLARE @intEmployersID  int                    
DECLARE @intJobsID   int                    
DECLARE @intLogLoadID  int                    
DECLARE @intTestMode  int                    
DECLARE @intAuditMode  int                    
DECLARE @intTrackChanges int                    
                    
SET  @intEmployersID  = 20015                    
SET  @intJobsID    = 1424                
SET  @intLogLoadID   = -1                    
SET  @intTestMode   = 1                    
SET  @intAuditMode  = 0                    
SET  @intTrackChanges = 0                    
                    
                    
EXEC  [dbo].[sp_TCS_JobLogic_DrPepperSnappleGroup_T01]    @intEmployersID,                     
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
                    
SET @varStoredProc = 'sp_TCS_JobLogic_DrPepperSnappleGroup_T01'                    
             
/*****************************************************************************                    
 Update Reporting Group                   
******************************************************************************/                     
          
SET @varLogMsg = 'Update Reporting Group'                    
          
Update DOFMLA2          
Set           
 DOFMLA2.HoursWorkedInPast12Months = Replicate ('0',6-Len (RTrim (Cast (DOFMLA2.HoursWorkedInPast12Months * 52 As Char(6))))) + RTrim (Cast (DOFMLA2.HoursWorkedInPast12Months * 52 As Char(6))),          
 DOFMLA2.ReportingGroup = Case          
  When Rtrim (IsNull (DIDP.UnionIndicator,'')) = '' And DIDP.GroupAB = 'A' Then '000001'          
  When Rtrim (IsNull (DIDP.UnionIndicator,'')) = '' And DIDP.GroupAB = 'B' Then '000002'          
  Else (Select Top 1 DPLK.ReportingGroup From carDrPepperSnappleGroupLookup DPLK Where DPLK.mapJobsID = DOFMLA2.mapJobsID  And DPLK.PSACode = DIDP.PSACode)          
 End          
From DataOutTCSFMLA2 DOFMLA2          
Inner Join DataInTCSDrPepperSnappleGroup DIDP On          
  DIDP.mapEmployersID = DOFMLA2.mapEmployersID           
 and DIDP.mapJobsID = DOFMLA2.mapJobsID           
 and DIDP.CustomerNumber = DOFMLA2.CustomerNumber           
 and DIDP.EmployeeSSN = DOFMLA2.EmployeeID           
Where DOFMLA2.mapJobsId = @intJobsID          
          
Update DOFMLA2  
SET DOFMLA2.ReportingGroup = '099999'        
From DataOutTCSFMLA2 DOFMLA2           
Where DOFMLA2.mapJobsId = @intJobsID AND DOFMLA2.ReportingGroup IS NULL          
          
          
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR                    
          
/*****************************************************************************                    
 Update Division, PEG And Choice          
******************************************************************************/                     
          
SET @varLogMsg = 'Update Division, PEG And Choice'          
          
Update DOCvg          
Set          
 DOCvg.Division = Case          
  When DOCvg.Product In ('0008','0043','0045') Then '0001'            
  When DPLKSp.Division Is Not Null Then DPLKSp.Division           
  When DPLKGen.Division Is Not Null Then DPLKGen.Division           
  Else '0999'          
 End,          
 DOCvg.PolicyEligibilityGroupClass = Case          
  When DOCvg.Product In ('0008','0043','0045') Then '001'            
  When DPLKSp.PolicyEligibilityGroupClass Is Not Null Then DPLKSp.PolicyEligibilityGroupClass           
  When DPLKGen.PolicyEligibilityGroupClass Is Not Null Then DPLKGen.PolicyEligibilityGroupClass           
  Else '099'          
 End,          
 DOCvg.Choice= Case          
  When DODemo.WorkStateProvince In ('NY','NJ','HI') and DOCvg.Product In ('0008','0043','0045') Then '01'            
  When DPLKSp.Choice Is Not Null Then DPLKSp.Choice           
  When DPLKGen.Choice Is Not Null Then DPLKGen.Choice           
  Else '99'          
 End          
From DataOutTCSCoverage DOCvg          
Inner Join DataInTCSDrPepperSnappleGroup DIDP On          
  DIDP.mapEmployersID = DOCvg.mapEmployersID           
 and DIDP.mapJobsID = DOCvg.mapJobsID           
 and DIDP.CustomerNumber = DOCvg.CustomerNumber           
 and DIDP.EmployeeSSN = DOCvg.EmployeeID           
Inner Join DataOutTCSDemo DODemo On          
  DODemo.mapEmployersID = DOCvg.mapEmployersID           
 and DODemo.mapJobsID = DOCvg.mapJobsID           
 and DODemo.mapFileLoadLogID = DOCvg.mapFileLoadLogID           
 and DODemo.CustomerNumber = DOCvg.CustomerNumber           
 and DODemo.EmployeeID = DOCvg.EmployeeID           
Left Outer Join carDrPepperSnappleGroupLookup DPLKSp On          
  DPLKSp.mapJobsID = DOCvg.mapJobsID           
 and DPLKSp.OptionIDCode = Case DOCvg.EarningsPeriod          
        When 'WK' Then DIDP.OptionIdCodeSTD          
        When 'MO' Then DIDP.OptionIdCodeLTD          
       End          
 and DPLKSp.PSACode = IsNull (DIDP.PSACode,'')          
 and DPLKSp.UnionIndicator = IsNull (DIDP.UnionIndicator,'')           
 and DPLKSp.GroupAB = IsNull (DIDP.GroupAB,'')          
Left Outer Join carDrPepperSnappleGroupLookup DPLKGen On          
  DPLKGen.mapJobsID = DOCvg.mapJobsID           
 and DPLKGen.OptionIDCode = Case DOCvg.EarningsPeriod          
        When 'WK' Then DIDP.OptionIdCodeSTD          
        When 'MO' Then DIDP.OptionIdCodeLTD          
       End          
 and DPLKGen.PSACode = IsNull (DIDP.PSACode,'')          
 and DPLKGen.UnionIndicator = IsNull (DIDP.UnionIndicator,'')           
 and DPLKGen.GroupAB = 'All'          
Where DOCvg.mapJobsId = @intJobsID      
    
Update DOCvg    
   Set  DOCvg.Division = '0999'    
      From DataOutTCSCoverage DOCvg      
Where DOCvg.Division is NULL AND DOCvg.mapJobsId = @intJobsID     
            
Update DOCvg          
 Set DoCvg.EmployeePostTaxContribution = '000000'          
From DataOutTCSCoverage DOCvg          
Where DOCvg.Division = '0999'          
 And DOCvg.PolicyEligibilityGroupClass  = '099'          
 And DOCvg.Choice = '99'          
 And DOCvg.mapJobsId = @intJobsID          
           
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR                    
          
/*****************************************************************************                    
 Remove NULL records                  
******************************************************************************/                     
SET @varLogMsg = 'Remove NULL Records'             
          
DELETE FROM DataOutTCSDemo          
WHERE (CustomerNumber IS NULL)            
 AND( mapJobsID = @intJobsID )          
           
DELETE FROM DataOutTCSCoverage          
WHERE (CustomerNumber IS NULL)            
 AND( mapJobsID = @intJobsID )          
           
DELETE FROM DataOutTCSDeduction          
WHERE (CustomerNumber IS NULL)            
 AND( mapJobsID = @intJobsID )          
           
DELETE FROM DataOutTCSFMLA1          
WHERE (CustomerNumber IS NULL)            
 AND( mapJobsID = @intJobsID )          
           
DELETE FROM DataOutTCSFMLA2          
WHERE (CustomerNumber IS NULL)            
 AND( mapJobsID = @intJobsID )          
          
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
