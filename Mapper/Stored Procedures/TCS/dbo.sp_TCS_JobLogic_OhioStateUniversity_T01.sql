CREATE PROCEDURE stage.sp_TCS_JobLogic_OhioStateUniversity_T01 
(                
 @intEmployersID   as int,                 
 @intJobsID      as int,                
 @intLogLoadID    as int,                
 @intTestMode    as int,    
 @intAuditMode  as int,              
 @intTrackChanges as int              
)                
              
AS              
              
/**************************************************************************    
Purpose : This Proc will run job-specific logic for Ohio State University    
              
Inputs  : EmployersID              
   JobID              
   LoadLogID              
   TestMode              
               
Returns :   None              
              
Authors : Sean Macklin QC#98745  09/16/2010              
              
History:  Felipe De Jesus QC# 163482 07/24/2012             
              
Notes:                
              
Sample:              
              
DECLARE @intEmployersID  int              
DECLARE @intJobsID   int              
DECLARE @intLogLoadID  int              
DECLARE @intTestMode  int              
              
SET  @intEmployersID  = 20002              
SET  @intJobsID    = 1401              
SET  @intLogLoadID   = -1              
SET  @intTestMode   = 1              
              
EXEC  [dbo].sp_TCS_JobLogic_OhioStateUniversity_T01   @intEmployersID,               
               @intJobsID,              
               @intLogLoadID,              
               @intTestMode           
*******************************************************************/              
              
DECLARE @intError    int              
DECLARE @varMessage    varchar(255)              
DECLARE @varSPName    varchar(50)              
DECLARE @varStoredProc   varchar(200)              
DECLARE @varLogMsg    varchar(200)              
    
DECLARE @customerNumber varchar(25)              
DECLARE @customerName varchar(100)    
    
SET NOCOUNT ON              
              
SET @varStoredProc = 'sp_TCS_JobLogic_OhioStateUniversity_T01'        
SET @customerNumber = '330949245'    
SET @customerName = 'Ohio State University'          
    
/*****************************************************************************              
 TCS Mapping - Convert State To Abbreviation           
******************************************************************************/               
/*    
SET @varLogMsg = 'TCS Mapping - Convert State To Abbreviation'       
    
EXEC sp_br_StateToAbbreviation @intJobsID, @intEmployersID, 'DataOutTCSDemo', 'ResidenceStateProvince'    
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR            
*/    
/*****************************************************************************              
 TCS Mapping - STD Coverage Record Mapping             
******************************************************************************/               
    
SET @varLogMsg = 'TCS Mapping - STD Coverage Record Mapping'       
    
INSERT INTO DataOutTCSCoverage    
(    
 mapEmployersID,    
 mapJobsID,    
 RecordType,    
 CustomerNumber,    
 EmployeeID,    
 Product,    
 Policy,    
 Division,    
 PolicyEligibilityGroupClass,    
 Choice,    
 EffectiveDateofEmployeeCoverage,    
 CoverageTerminationDate,    
 Earnings,    
 EarningsPeriod,    
 EmployeePostTaxContribution      
)    
SELECT DISTINCT    
 @intEmployersID,          --mapEmployersID    
 @intJobsID,            --mapJobsID    
 '03',             --RecordType    
 @customerNumber,          --CustomerNumber    
 DI.Field1,            --EmployeeID    
 '0031',             --Product    
 '00121156',            --Policy    
 IsNull (DL.Field3,'0999'),       --Division    
 '001',             --PolicyEligibilityGroupClass                 
 '01',             --Choice    
 CONVERT(varchar(10),CONVERT(datetime, STD.CoverageEffectiveDate), 101), --EffectiveDateofEmployeeCoverage    
 CONVERT(varchar(10),CONVERT(datetime, STD.CoverageTerminationDate), 101), --CoverageTerminationDate    
 Replace (Str (Round (Cast (DI.Field8 As Decimal) / 52,0),8,0),' ','0'),     --Earnings    
 'WK ',             --EarningsPeriod    
 '100000'            --EmployeePostTaxContribution    
FROM DataInGeneric DI    
Inner Join DataInOSUSTD STD     
 On STD.mapJobsId = DI.mapJobsId And STD.SocialSecurityNumber = DI.Field1    
  And STD.RecordId = (Select Top 1 RecordId From DataInOSUSTD STD2 Where STD2.SocialSecurityNumber = STD.SocialSecurityNumber Order By IsNull (CoverageTerminationDate,'') Desc)    
Left Outer Join mapJobDataConfig DL On DL.mapJobId = DI.mapJobsId And DL.Field1 = DI.Field34    
WHERE DI.mapEmployersID = @intEmployersID    
 AND DI.mapJobsID = @intJobsID    
    
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR             
    
/*****************************************************************************              
 TCS Mapping - LTD Coverage Record Mapping             
******************************************************************************/               
    
SET @varLogMsg = 'TCS Mapping - LTD Coverage Record Mapping'       
    
INSERT INTO DataOutTCSCoverage    
(    
 mapEmployersID,    
 mapJobsID,    
 RecordType,    
 CustomerNumber,    
 EmployeeID,    
 Product,    
 Policy,    
 Division,    
 PolicyEligibilityGroupClass,    
 Choice,    
 EffectiveDateofEmployeeCoverage,    
 CoverageTerminationDate,    
 Earnings,    
 EarningsPeriod,    
 EmployeePostTaxContribution      
)    
SELECT DISTINCT    
 @intEmployersID,          --mapEmployersID    
 @intJobsID,            --mapJobsID    
 '03',             --RecordType    
 @customerNumber,          --CustomerNumber    
 DI.Field1,            --EmployeeID    
 '0038',             --Product    
 '00121156',            --Policy    
 IsNull (DL.Field3,'0999'),       --Division    
 Case    
  When STD.SocialSecurityNumber Is Not Null Then '001'    
  Else '002'    
 End,             --PolicyEligibilityGroupClass    
 '01',             --Choice    
 CONVERT(varchar(10),CONVERT(datetime, DI.Field24), 101), --EffectiveDateofEmployeeCoverage      
 CONVERT(varchar(10),CONVERT(datetime, DI.Field25), 101), --CoverageTerminationDate    
 Replace (Str (Round (Cast (DI.Field8 As Decimal) / 12,0),8,0),' ','0'),       --Earnings    
 'MO ',             --EarningsPeriod    
 '000000'            --EmployeePostTaxContribution    
FROM DataInGeneric DI    
Left Outer Join mapJobDataConfig DL On DL.mapJobId = DI.mapJobsId And DL.Field1 = DI.Field34      
Left Outer Join DataInOSUSTD STD On STD.SocialSecurityNumber = DI.Field1    
WHERE DI.mapEmployersID = @intEmployersID    
 AND DI.mapJobsID = @intJobsID    
     
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR       
    
/*****************************************************************************              
 Remove NULL records (Since we're importing 2 files, we can't use the skip trailer     
 rows registry key since the second file doesn't have one.          
******************************************************************************/          
       
  
/*  
  
QC #  
"De Jesus commands thou shalt not delete..." - Richard Collins  
  
   
SET @varLogMsg = 'Remove NULL Records'       
  
  
DELETE FROM DataOutTCSDemo    
WHERE EmployeeId = 'TOTAL REC'    
 AND mapJobsID = @intJobsID    
     
DELETE FROM DataOutTCSCoverage    
WHERE (EmployeeId = 'TOTAL REC' or EmployeeId Is Null)    
 AND mapJobsID = @intJobsID    
     
DELETE FROM DataOutTCSDeduction    
WHERE EmployeeId = 'TOTAL REC'    
 AND mapJobsID = @intJobsID    
     
DELETE FROM DataOutTCSFMLA1    
WHERE EmployeeId = 'TOTAL REC'  
 AND mapJobsID = @intJobsID    
     
DELETE FROM DataOutTCSFMLA2    
WHERE EmployeeId = 'TOTAL REC'    
 AND mapJobsID = @intJobsID    
    
  */  
  -- Updated Procedure on 7/6/2012  
SET @varLogMsg = 'Remove NULL Records from DataOutTCSDemo'       
    
UPDATE DO  
SET DO.ErrorFlag = 1  
FROM DataOutTCSDemo  DO  
WHERE EmployeeID = 'TOTAL REC'    
 AND mapJobsID = @intJobsID    
     
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR      
  
SET @varLogMsg = 'Remove NULL Records from DataOutTCSCoverage'       
    
UPDATE DO  
SET DO.ErrorFlag = 1  
FROM DataOutTCSCoverage DO  
WHERE (EmployeeID = 'TOTAL REC' or EmployeeId Is Null)    
 AND mapJobsID = @intJobsID    
     
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    
  
SET @varLogMsg = 'Remove NULL Records from DataOutTCSDeduction'       
    
UPDATE DO  
SET DO.ErrorFlag = 1  
FROM DataOutTCSDeduction DO  
WHERE EmployeeID = 'TOTAL REC'    
AND mapJobsID = @intJobsID   
     
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR      
  
SET @varLogMsg = 'Remove NULL Records from DataOutTCSFMLA1'       
    
UPDATE DO  
SET DO.ErrorFlag = 1  
FROM DataOutTCSFMLA1 DO  
WHERE EmployeeID = 'TOTAL REC'    
AND mapJobsID = @intJobsID   
     
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    
  
SET @varLogMsg = 'Remove NULL Records from DataOutTCSFMLA2'       
    
UPDATE DO  
SET DO.ErrorFlag = 1  
FROM DataOutTCSFMLA2 DO  
WHERE EmployeeID = 'TOTAL REC'    
AND mapJobsID = @intJobsID   
     
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    
  
/*****************************************************************************              
 Removing Records from Final OutFile where EmploymentTerminationDate is older than 6 months.   
  -- Termination Logic error out ErrorFlag (2)  
   Removing Records from Final OutFile where CoverageTerminationDate is older than 6 months.   
  -- Termination Logic error out ErrorFlag (3)  
******************************************************************************/   
SET @varLogMsg = 'Remove Records older than 6 months from Demo Table'  
  
UPDATE DO  
SET DO.ErrorFlag = '2'  
FROM DataOutTCSDemo DO  
WHERE DO.mapJobsID = @intJobsID  
AND ISNULL(DO.EmploymentTerminationDate,'') <> ''  
AND DO.EmploymentTerminationDate < DATEADD(MM, -6, GETDATE())  
  
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR   
  
  
SET @varLogMsg = 'Remove Records older than 6 months from Coverage Table'  
  
UPDATE CO  
SET CO.ErrorFlag = '3'  
FROM DataOutTCSCoverage CO  
WHERE CO.mapJobsID = @intJobsID
AND ISNULL(CO.CoverageTerminationDate,'') <> ''
AND CO.CoverageTerminationDate < DATEADD(MM, -6, GETDATE())


UPDATE DC 
SET ErrorFlag = '3' 
from DataOutTCSCoverage DC 
inner join DataOutTCSDemo DO 
on DO.EmployeeID = DC.EmployeeID 
and DO.mapJobsID = DC.mapJobsID 
WHERE DC.mapJobsID = @intJobsID
AND DO.Errorflag = '2'
  
  
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR   

    
/*****************************************************************************              
 Update Trailer Record Counts    
******************************************************************************/          
       
SET @varLogMsg = 'Update Trailer Record Counts'       
EXEC sp_TCS_Update_TrailerCounts @intEmployersID, @intJobsID, @intLogLoadID     
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR     
    
/*****************************************************************************              
 Update carOSUEmployeeOrganization Table    
******************************************************************************/               
    
SET @varLogMsg = 'Update carOSUEmployeeOrganization Table'       
    
Declare @dtRowDate DateTime    
Set @dtRowDate = GetDate()    
Set @dtRowDate = '2011-06-03'    
    
Update carOSUEmployeeOrganization    
 Set RowEndDate = @dtRowDate    
From DataInGeneric Di    
Inner Join carOSUEmployeeOrganization EO on EO.SSN = Di.Field1    
Where mapJobsId = @intJobsID    
 And EO.Organization <> DI.Field34    
 And Di.Field1 <> 'TOTAL REC'     
 And EO.RowEndDate = '9999-12-31 23:59:59.990'    
    
Insert Into carOSUEmployeeOrganization (    
 SSN,    
 RowBeginDate,    
 RowEndDate,    
 Organization)    
Select     
 DI.Field1,    
 @dtRowDate,    
 '9999-12-31 23:59:59.990',    
 DI.Field34    
From DataInGeneric Di    
Inner Join carOSUEmployeeOrganization EO on EO.SSN = Di.Field1 And EO.RowEndDate = @dtRowDate    
Where mapJobsId = @intJobsID    
 And Di.Field1 <> 'TOTAL REC'     
    
Insert Into carOSUEmployeeOrganization (    
 SSN,    
 RowBeginDate,    
 RowEndDate,    
 Organization)    
Select     
 DI.Field1,    
 @dtRowDate,    
 '9999-12-31 23:59:59.990',    
 DI.Field34    
From DataInGeneric Di    
Left Outer Join carOSUEmployeeOrganization EO on EO.SSN = Di.Field1    
Where mapJobsId = @intJobsID    
 And Di.Field1 <> 'TOTAL REC'     
 And EO.SSN Is Null    
    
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

go
dba.stagetodbo
go
