CREATE PROCEDURE stage.sp_JobLogic_PEBB_eEnroll_5010  
 (                    
  @intClientID    as int,                     
  @intJobID      as int,                  
  @intSystemID  as int,                   
  @intJobRunLogID    as int,                    
  @intTestMode    as int,                    
  @intAuditMode    as int,                    
  @intTrackChanges as int                    
 )                    
                  
AS                  
                  
/******************************************************************                  
Purpose : This proc will map PEBB 5010 834 Data to the EeEnroll Spec                
                  
Inputs  :   ClientID                  
   JobID                  
   LoadLogID                  
   TestMode                  
   AuditMode                  
   TrackChanges                  
                    
Returns :   None                  
                  
Authors : G FINN 01/25/2012                
                  
                
                  
Notes :                  
                  
*******************************************************************/                  
                  
DECLARE @intError    INT          
DECLARE @intDivClassErr INT                
DECLARE @varMessage    VARCHAR(255)                  
DECLARE @varSPName    VARCHAR(50)                  
                  
DECLARE @varStoredProc   VARCHAR(200)                  
DECLARE @varLogMsg    VARCHAR(200)                  
                
                
DECLARE @intNameInfoSegmentID   INT                                            
DECLARE @intAddressInfoSegmentID   INT                  
DECLARE @intAdditionalAddressInfoSegmentID   INT                                           
DECLARE @intGenderInfoSegmentID   INT                                            
DECLARE @intPayrollCenterInfoSegmentID   INT                                            
DECLARE @intEmploymentInfoSegmentID   INT                                            
DECLARE @intBenefitSelectionInfoSegmentID INT                
                     
                                            
                                      
                                            
/*************************************************************************                                            
 Set the Segment Id's for 5010 Files                                            
*************************************************************************/                                
SET @intPayrollCenterInfoSegmentID = 12                     
SET @intEmploymentInfoSegmentID = 14                                       
SET @intNameInfoSegmentID = 15                   
SET @intGenderInfoSegmentID = 19                                            
SET @intAddressInfoSegmentID = 28              
SET @intAdditionalAddressInfoSegmentID=29               
SET @intBenefitSelectionInfoSegmentID=54               
                
                
                
                   
                
                
                  
SET NOCOUNT ON                  
                
                
BEGIN TRY                
                  
SET @varStoredProc = 'sp_JobLogic_PEBB_eEnroll'                  
                  
                  
/******************************************************************                                                            
Add the Employee Records and Store in Temp Table                                                      
*******************************************************************/                                
                               
                               
 SET @varLogMsg = 'Add the Employee Records and Store in Temp Table';                                   
                             
                  
                           
              
SELECT DISTINCT                 
 [INS].[EmployeeID] as 'EmployeeId',                
 [INS].[RecordId] as 'RecordID',                
 '025758' AS 'Policy',                 
 DivMap.Division,                
 NM1.NM104_Name_First AS 'FirstName',                
 NM1.NM103_Name_Last_Org_Name as 'LastName',                
 NM1.NM105_Name_Middle as 'MiddleName',                
 NM1.NM107_Name_Suffix as 'Suffix',                
 LEFT(DMG.DMG03_Gender_Code,1) as 'Gender',                
 SUBSTRING(DMG.DMG02_Date_Time_Period,5,2) + '/' +  SUBSTRING(DMG.DMG02_Date_Time_Period,7,2)  + '/' + SUBSTRING(DMG.DMG02_Date_Time_Period,1,4) as 'DOB',                
 N3.N301_Address_Information as 'AddressLine1',                
 N3.N302_Address_Information as 'AddressLine2',                
 N4.N401_City_Name as 'City',                
 N4.N402_State_Or_Prov_Code as 'StateCode',                
 N4.N403_Postal_Code as 'PostalCode',                
 SUBSTRING(REF.REF02_Reference_Ident,12,5) as 'AgencySiteCode',                
 SUBSTRING(DTP_Hire.DTP03_Date_Time_Period,5,2) + '/' +  SUBSTRING(DTP_Hire.DTP03_Date_Time_Period,7,2)  + '/' + SUBSTRING(DTP_Hire.DTP03_Date_Time_Period,1,4) as 'DOH',                
 SUBSTRING(DTP_Term.DTP03_Date_Time_Period,5,2) + '/' +  SUBSTRING(DTP_Term.DTP03_Date_Time_Period,7,2)  + '/' + SUBSTRING(DTP_Term.DTP03_Date_Time_Period,1,4) as 'TermDate',              
 CASE WHEN DTP_Term.DTP03_Date_Time_Period IS NULL  THEN NULL ELSE 'TE' END as 'TermReason',                
 SUBSTRING(REF.REF02_Reference_Ident,12,5) as 'MemberLocation',                
 '0001'  as 'Class'               
 INTO #EmployeeList              
                 
                
FROM                 
 DataIN834INS INS                
INNER JOIN                 
 (SELECT EmployeeID, RecordID, Rank() OVER (PARTITION BY EmployeeID                            
     ORDER BY RecordID DESC) AS ActivityRank  FROM DATAIN834INS WHERE MAPJOBSID=@intJobID) AS INS_POSITIVE                
ON INS.RecordID = INS_POSITIVE.RecordID AND INS_POSITIVE.ActivityRank=1                
                
LEFT JOIN                 
 DataIn834REF REF ON INS.mapJobsId=REF.mapJobsId AND INS.RecordID=REF.ParentRecordID AND REF.mapSegmentID=@intPayrollCenterInfoSegmentID                
LEFT JOIN                 
 DataIn834NM1 NM1 ON INS.mapJobsId=NM1.mapJobsId AND INS.RecordID=NM1.ParentRecordID AND NM1.mapSegmentID=@intNameInfoSegmentID                
LEFT JOIN                 
 DataIn834DMG DMG ON INS.mapJobsId=DMG.mapJobsId AND INS.RecordID=DMG.ParentRecordID AND DMG.mapSegmentID=@intGenderInfoSegmentID                
LEFT JOIN                 
 DataIn834DTP DTP_Hire ON INS.mapJobsId=DTP_Hire.mapJobsId AND INS.RecordID=DTP_Hire.ParentRecordID AND DTP_Hire.mapSegmentID=@intEmploymentInfoSegmentID AND DTP_Hire.DTP01_Date_Time_Qualifier='336'                
LEFT JOIN                 
 DataIn834DTP DTP_Term ON INS.mapJobsId=DTP_Term.mapJobsId AND INS.RecordID=DTP_Term.ParentRecordID AND DTP_Term.mapSegmentID=@intEmploymentInfoSegmentID AND DTP_Term.DTP01_Date_Time_Qualifier='337'                
LEFT JOIN                 
 DataIn834N3 N3 ON INS.mapJobsId=N3.mapJobsId AND INS.RecordID=N3.ParentRecordID AND N3.mapSegmentID=@intAddressInfoSegmentID                
LEFT JOIN                 
 DataIn834N4 N4 ON INS.mapJobsId=N4.mapJobsId AND INS.RecordID=N4.ParentRecordID AND N4.mapSegmentID=@intAdditionalAddressInfoSegmentID                
LEFT JOIN                 
 carPEBBDivisionMap DivMap ON DivMap.AgencyNumber=SUBSTRING(REF.REF02_Reference_Ident,12,5)                
                
WHERE                
 INS.mapJobsId=@intJobID                
               
          
          
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg         
          
/*************************************************************************                                    
 Check for Invalid Division Mapping                                    
*************************************************************************/            
              
              
 SET @varLogMsg = ' Check for Invalid Division Mapping '           
         
                                 
        
SET @intDivClassErr = 0                                    
                                    
SELECT @intDivClassErr = COUNT(*)                                    
FROM #EmployeeList EMP                                    
WHERE                 
 EMP.Division IS NULL                                    
                                 
IF (@intDivClassErr > 0)                                    
 BEGIN                                    
  SET @varMessage =  'Job HALTED - Missing Division Mapping For ' + CAST(@intDivClassErr AS VARCHAR) + ' Employees'                
  RAISERROR(@varMessage, 16, 1)                                    
  RETURN                                    
 END               
          
          
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg          
          
          
          
          
          
          
              
              
/******************************************************************                                                            
  Add the Benefit Records                                               
*******************************************************************/                 
              
 SET @varLogMsg = 'Add the Benefit Records and Store in Temp Table'                      
               
               
SELECT DISTINCT                
  HD.RecordId AS 'HDRecordID',                
  HD.ParentRecordID,                
  HD.EmployeeID,                 
  RANK() OVER (PARTITION BY HD.EmployeeID,CASE WHEN RIGHT(REPLACE(HD.HD04_Plan_Cvrg_Description,char(13),''),1) = '9' THEN 'SP' ELSE 'EE' END       
  ORDER BY       
  CAST(SUBSTRING(DTP.DTP03_Date_Time_Period ,5,2) + '/' +  SUBSTRING(DTP.DTP03_Date_Time_Period ,7,2)  + '/' + SUBSTRING(DTP.DTP03_Date_Time_Period ,1,4) AS DATETIME) ASC,      
  CAST(SUBSTRING(DTP_Term.DTP03_Date_Time_Period ,5,2) + '/' +  SUBSTRING(DTP_Term.DTP03_Date_Time_Period ,7,2)  + '/' + SUBSTRING(DTP_Term.DTP03_Date_Time_Period ,1,4)  AS DATETIME) DESC           
        
  ) AS 'BenefitOrder' ,          
  HD.HD04_Plan_Cvrg_Description as 'PlanCode',                
  'BenefitId'=CASE                 
  WHEN RIGHT(REPLACE(HD.HD04_Plan_Cvrg_Description,char(13),''),1) = '9' THEN 'TS'                 
  WHEN RIGHT(REPLACE(HD.HD04_Plan_Cvrg_Description,char(13),''),1) NOT IN  ('S','9') THEN 'TE'                 
  END ,              
  SUBSTRING(DTP.DTP03_Date_Time_Period ,5,2) + '/' +  SUBSTRING(DTP.DTP03_Date_Time_Period ,7,2)  + '/' + SUBSTRING(DTP.DTP03_Date_Time_Period ,1,4) as 'BenefitEffectiveDate',             
  SUBSTRING(DTP_Term.DTP03_Date_Time_Period ,5,2) + '/' +  SUBSTRING(DTP_Term.DTP03_Date_Time_Period ,7,2)  + '/' + SUBSTRING(DTP_Term.DTP03_Date_Time_Period ,1,4) AS 'BenefitTermDate',             
  'EmployeeeType'=CASE WHEN RIGHT(REPLACE(HD.HD04_Plan_Cvrg_Description,char(13),''),1) = '9' THEN 'SP' ELSE 'EE' END,                
  REVERSE                
  (                
  SUBSTRING                
  (                
   SUBSTRING                
  (                
    REVERSE(REF.REF02_Reference_Ident),                
    CHARINDEX(',',REVERSE(REF.REF02_Reference_Ident))+1,                
    LEN(REF.REF02_Reference_Ident)                
    ) ,                
  1,                 
  CHARINDEX(',',SUBSTRING(REVERSE(REF.REF02_Reference_Ident),                
  CHARINDEX(',',REVERSE(REF.REF02_Reference_Ident))+1,LEN(REF.REF02_Reference_Ident)))-1              
  )                
 ) AS 'BenefitSelectionAmount',                
  REVERSE(SUBSTRING(REVERSE(REF.REF02_Reference_Ident ),1,CHARINDEX(',',REVERSE(REF.REF02_Reference_Ident))-1)) AS 'Email'                 
  INTO #BenefitList              
                 
                
FROM DataIn834HD HD                
LEFT JOIN                
DataIn834DTP DTP ON DTP.mapJobsID=HD.mapJobsID AND dtp.ParentRecordID=HD.RecordID and dtp.DTP01_Date_Time_Qualifier='348'                
LEFT JOIN                
DataIn834DTP DTP_Term ON DTP_Term.mapJobsID=HD.mapJobsID AND DTP_Term.ParentRecordID=HD.RecordID and DTP_Term.DTP01_Date_Time_Qualifier='349'                
LEFT JOIN                
DataIn834REF REF ON REF.mapJobsID=HD.mapJobsID AND REF.ParentRecordID=HD.RecordID and REF.mapSegmentID=@intBenefitSelectionInfoSegmentID                
                
WHERE                 
 HD.mapJobsID=@intJobID                                         
        
                
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg               
                
          
                
/******************************************************************                                                            
  Add the Records to DataIOeEnroll                                              
*******************************************************************/            
  SET @varLogMsg = 'Add the Records to DataIOeEnroll'                  
                  
INSERT INTO DataIOeEnroll                
                
(                
[mapDataChangeDate],                 
[mapJobID],                 
[mapJobRunLogID],                 
[mapDirectionFlag],                 
[mapSystemID],                 
[mapClientID],                 
[mapRecordType],                 
[SubscriberID],                 
[MemberID],                 
[eeMemberID],                 
[PolicyNumber],                
[Division],                 
[FirstName],                
[LastName],                
[MiddleName],                
[Suffix],                
[Gender],                
[DOB],                
[AddressLine1],                
[AddressLine2],                
[City],                
[State],                
[PostalCode],                
[AgencySiteCode],                
[DOH],                 
[TermDate],                 
[TermReason],                 
[MemberLocation],                
[Class],          
[UserEmail],                
[BenefitID1],                
[PlanCode1],                
[BenefitQualifyingDate1],                
[BenefitTermDate1],                
[BenefitSelectionAmount1],                
[BenefitID2],                
[PlanCode2],                
[BenefitQualifyingDate2],                
[BenefitTermDate2],                
[BenefitSelectionAmount2],              
[BenefitID3],                
[PlanCode3],                
[BenefitQualifyingDate3],                
[BenefitTermDate3],                
[BenefitSelectionAmount3]  ,              
[BenefitID4],                
[PlanCode4],                
[BenefitQualifyingDate4],                
[BenefitTermDate4],                
[BenefitSelectionAmount4],          
[EffectiveDate]            
)                
                
(                
SELECT DISTINCT                 
 getDate(),                 
 @intJobID,                 
 @intJobRunLogID,                 
 '0',                 
 @intSystemID,                 
 @intClientID,                 
 'D',                 
 EMP.EmployeeID,                
 EMP.EmployeeID,                 
 EMP.EmployeeID,                 
 EMP.Policy,                 
 EMP.Division,                
 ISNULL(REPLACE(EMP.FirstName,Char(13),''),''),                
 ISNULL(REPLACE(EMP.LastName,Char(13),''),''),               
 ISNULL(REPLACE(EMP.MiddleName,Char(13),''),''),                
 ISNULL(REPLACE(EMP.Suffix,Char(13),''),''),                 
 ISNULL(REPLACE(EMP.Gender,Char(13),''),''),                  
 ISNULL(REPLACE(EMP.DOB,Char(13),''),''),                  
 ISNULL(REPLACE(EMP.AddressLine1,Char(13),''),''),                   
 ISNULL(REPLACE(EMP.AddressLine2,Char(13),''),''),                 
 ISNULL(REPLACE(EMP.City,Char(13),''),''),                  
 ISNULL(REPLACE(EMP.StateCode,Char(13),''),''),                   
 ISNULL(REPLACE(EMP.PostalCode,Char(13),''),''),                 
 ISNULL(REPLACE(EMP.AgencySiteCode,Char(13),''),''),                
 ISNULL(REPLACE(EMP.DOH,Char(13),''),''),                 
 ISNULL(REPLACE(EMP.TermDate,Char(13),''),''),                
 ISNULL(REPLACE(EMP.TermReason,Char(13),''),''),                  
 ISNULL(EMP.MemberLocation,''),               
 ISNULL(EMP.Class,''),             
 ISNULL(REPLACE(EE_EMAIL.Email,Char(13),''),''),                 
 ISNULL(EEBEN1.BENEFITID,''),                     
 ISNULL(REPLACE(EEBEN1.PlanCode,Char(13),''),''),                  
 ISNULL(REPLACE(EEBEN1.BenefitEffectiveDate,Char(13),''),''),                    
 ISNULL(REPLACE(EEBEN1.BenefitTermDate,Char(13),''),''),                   
 ISNULL(REPLACE(CASE WHEN CHARINDEX('K',EEBEN1.BenefitSelectionAmount) >0 THEN           
   REPLACE(EEBEN1.BenefitSelectionAmount,'K','') * 1000           
   ELSE EEBEN1.BenefitSelectionAmount END ,Char(13),''),''),               
 ISNULL(EEBEN2.BENEFITID,''),              
 ISNULL(REPLACE(EEBEN2.PlanCode,Char(13),''),''),                     
 ISNULL(REPLACE(EEBEN2.BenefitEffectiveDate,Char(13),''),''),                   
 ISNULL(REPLACE(EEBEN2.BenefitTermDate,Char(13),''),''),                   
 ISNULL(REPLACE(CASE WHEN CHARINDEX('K',EEBEN2.BenefitSelectionAmount) >0 THEN REPLACE(EEBEN2.BenefitSelectionAmount,'K','') * 1000 ELSE EEBEN2.BenefitSelectionAmount END ,Char(13),''),''),                  
 ISNULL(EESP1.BENEFITID,''),                   
 ISNULL(REPLACE(EESP1.PlanCode,Char(13),''),''),                    
 ISNULL(REPLACE(EESP1.BenefitEffectiveDate,Char(13),''),''),                   
 ISNULL(REPLACE(EESP1.BenefitTermDate,Char(13),''),''),                   
 ISNULL(REPLACE(CASE WHEN CHARINDEX('K',EESP1.BenefitSelectionAmount) >0 THEN REPLACE(EESP1.BenefitSelectionAmount,'K','') * 1000 ELSE EESP1.BenefitSelectionAmount END ,Char(13),''),''),                  
 ISNULL(EESP2.BENEFITID,''),                  
 ISNULL(REPLACE(EESP2.PlanCode,Char(13),''),''),                    
 ISNULL(REPLACE(EESP2.BenefitEffectiveDate,Char(13),''),''),                   
 ISNULL(REPLACE(EESP2.BenefitTermDate,Char(13),''),''),                   
 ISNULL(REPLACE(CASE WHEN CHARINDEX('K',EESP2.BenefitSelectionAmount) >0 THEN REPLACE(EESP2.BenefitSelectionAmount,'K','') * 1000 ELSE EESP2.BenefitSelectionAmount END ,Char(13),''),''),            
 ISNULL(REPLACE(EEBEN1.BenefitEffectiveDate,Char(13),''),'')           
                
FROM                 
 #EmployeeList EMP                
LEFT JOIN                 
 #BenefitList EEBEN1 ON EEBEN1.EmployeeId=EMP.EmployeeId AND EEBEN1.EmployeeeType='EE' AND EEBEN1.BenefitOrder=1                
LEFT JOIN                
 #BenefitList EEBEN2 ON  EEBEN2.EmployeeId=EMP.EmployeeId AND EEBEN2.EmployeeeType='EE' AND EEBEN2.BenefitOrder=2                
LEFT JOIN                 
 #BenefitList EESP1 ON EESP1.EmployeeId=EMP.EmployeeId AND EESP1.EmployeeeType='SP' AND EESP1.BenefitOrder=1                
LEFT JOIN                 
 #BenefitList EESP2 ON EESP2.EmployeeId=EMP.EmployeeId AND EESP2.EmployeeeType='SP' AND EESP2.BenefitOrder=2                
LEFT JOIN                 
 #BenefitList EE_EMAIL ON  EE_EMAIL.EmployeeId=EMP.EmployeeId AND EE_EMAIL.EmployeeeType='EE' AND EE_EMAIL.BenefitOrder=(SELECT MAX(BenefitOrder) FROM #BenefitList WHERE EmployeeeType='EE' AND EmployeeId=EMP.EmployeeId)                
)                
                
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg       
                
                  
                
END TRY                
                
BEGIN CATCH                
                
 --Get the SP Name                                              
   SELECT @varSPName = OBJECT_NAME(@@PROCID)                                              
                                              
   -- Store the Error Message in the var                                              
   SELECT @varMessage = 'Error Number is:' + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)                                              
                                                 
   --This will Raise the Error with the SP Name :: Error Message Set Above                                              
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                                       
                                                 
   /*************************************************************************                                              
    Log Error and Conclude Job Logging to mapDataProcessorMonitor                                              
   *************************************************************************/                                              
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0                                              
                                   
                                                 
   RAISERROR(@varMessage, 16, 1)                                              
END CATCH 

go
dba.stagetodbo
go
