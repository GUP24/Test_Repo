      --sp_BATL_CustomTrackChange                                    
    --EXEC DBA.STAGETODBO                                           
CREATE PROCEDURE [stage].sp_JobLogic_PEBB_eEnroll_PostArchive                                  
      (                                              
       @intClientID    as int,                                              
       @intJobID      as int              
      )                                              
                                              
                                              
AS                                            
                                          
                                         
                                              
/******************************************************************                                              
Purpose :                                              
.........................  (Job Id# 1889)                                    
                                              
Returns : None                                              
                                              
Authors : Gaye Finn 01/26/2012                         
                                              
History:                                              
                                             
                                              
Notes:                                              
                                              
*******************************************************************/                                              
                                              
                                              
DECLARE @varStoredProc   varchar(200)                                              
DECLARE @varLogMsg    varchar(500)                                              
                                      
DECLARE @varSPName  varchar(200)                                              
DECLARE @varMessage  varchar(200)                                              
DECLARE @iRowCount INT        
        
DECLARE @intArchiveLoadLogID  int           
DECLARE @vcRegValue     varchar(255)         
    
    
    
        
/*                                              
 DECLARE @intClientID  int                                              
 DECLARE @intJobID   int                                              
 DECLARE @intJobRunLogID  int                                              
 DECLARE @intTestMode  int                                              
 DECLARE @intAuditMode  int                                              
 DECLARE @intTrackChanges int                                              
                                              
 SET  @intClientID  = 2028                                              
 SET  @intJobID    = 1889                                        
 SET  @intJobRunLogID  = -1                                              
 SET  @intTestMode   = 0                                              
 SET  @intAuditMode  = 0                                              
 SET  @intTrackChanges = 1                                              
*/                                              
                                                    
                     
SET  @intArchiveLoadLogID = (SELECT TOP 1 ArchiveFileLoadLogID from mapFileLoadLog where mapjobsid=@intJobID order by mapFileLoadLogID desc)          
            
            
            
     
              
DECLARE @EmployeeChanges TABLE                
(                
mapRecordID bigint,               
EmployeeID VARCHAR(100),                
bNameChange BIT,                
bAddressChange BIT,                
bDOBChange BIT,                
bDOHChange BIT,                
bGenderChange BIT,                
bAgeChange BIT,                
bAgencyDivChange BIT,              
bClassChange BIT,             
bBenefit1Change BIT,                
bBenefit2Change BIT,                
bBenefit3Change BIT,                
bBenefit4Change BIT                
)           
                
                
                  
INSERT INTO @EmployeeChanges                
SELECT                
DataIO.mapRecordID                
,DataIO.MemberID                
,CASE WHEN DataIO.FirstName <>Arc.FirstName OR DataIO.LastName <>Arc.LastName OR DataIO.MiddleName <>Arc.MiddleName OR DataIO.Suffix <>Arc.Suffix THEN 1 ELSE 0 END            
,CASE WHEN DataIO.AddressLine1 <>Arc.AddressLine1 OR DataIO.AddressLine2 <>Arc.AddressLine2 OR DataIO.City <>Arc.City OR DataIO.[State] <>Arc.[State] OR DataIO.PostalCode <>Arc.PostalCode  THEN 1 ELSE 0 END                
,CASE WHEN DataIO.DOB <>Arc.DOB THEN 1 ELSE 0 END                
,CASE WHEN DataIO.DOH <>Arc.DOH THEN 1 ELSE 0 END                
,CASE WHEN DataIO.Gender <>Arc.Gender THEN 1 ELSE 0 END                
,CASE WHEN DataIO.UserEmail <>Arc.UserEmail THEN 1 ELSE 0 END                  
,CASE WHEN DataIO.MemberLocation <>Arc.MemberLocation OR DataIO.Division <>Arc.Division THEN 1 ELSE 0 END            
,CASE WHEN DataIO.Class <>Arc.Class THEN 1 ELSE 0 END              
,CASE WHEN CHARINDEX('eC',DataIO.mapActionCode)>0 THEN 1 ELSE 0 END        
,CASE WHEN CHARINDEX('eC',DataIO.mapActionCode)>0 THEN 1 ELSE 0 END             
,CASE WHEN CHARINDEX('spC',DataIO.mapActionCode)>0 THEN 1 ELSE 0 END        
,CASE WHEN CHARINDEX('spC',DataIO.mapActionCode)>0 THEN 1 ELSE 0 END             
                    
                      
                      
                
FROM                   
 DataIOeEnroll DataIO                  
INNER JOIN                   
 ArchiveDataIOeEnrollHistory Arc ON DataIO.MemberId = Arc.MemberId AND DataIO.mapJobID = Arc.mapJobID       AND Arc.mapArchiveBeginLogID<=@intArchiveLoadLogID AND Arc.mapArchiveEndLogID>=@intArchiveLoadLogID         
             
WHERE                   
 ISNULL(DataIO.mapActionCode,'C') <> 'N'              
AND                   
 DataIO.mapJobId=@intJobID                    
                  
              
              
              
              
/************************************************************************************************                                
  Clear any fields which do not need to be shown on the file              
************************************************************************************************/                    
              
              
                
 SET @varLogMsg = 'Clear any fields which do not need to be shown on the file'                         
                  
UPDATE DataIO                  
 SET              
  DataIO.Class =CASE WHEN (CHG.bClassChange=1) THEN DataIO.Class ELSE NULL END              
 ,DataIO.MemberLocation= CASE WHEN (CHG.bAgencyDivChange=1) THEN DataIO.MemberLocation ELSE NULL END              
 ,DataIO.AgencySiteCode= CASE WHEN (CHG.bAgencyDivChange=1) THEN DataIO.AgencySiteCode ELSE NULL END              
 ,DataIO.UserEmail= CASE WHEN (CHG.bAgeChange=1) THEN DataIO.UserEmail ELSE NULL END              
 ,DataIO.FirstName = CASE WHEN (CHG.bNameChange=1) THEN DataIO.FirstName ELSE NULL END              
 ,DataIO.MiddleName = CASE WHEN (CHG.bNameChange=1) THEN DataIO.MiddleName ELSE NULL END              
 ,DataIO.LastName = CASE WHEN (CHG.bNameChange=1) THEN DataIO.LastName ELSE NULL END              
 ,DataIO.Suffix= CASE WHEN (CHG.bNameChange=1) THEN DataIO.Suffix ELSE NULL END              
 ,DataIO.AddressLine1= CASE WHEN (CHG.bAddressChange=1) THEN DataIO.AddressLine1 ELSE NULL END              
 ,DataIO.AddressLine2= CASE WHEN (CHG.bAddressChange=1) THEN DataIO.AddressLine2 ELSE NULL END              
 ,DataIO.City= CASE WHEN (CHG.bAddressChange=1) THEN DataIO.City ELSE NULL END              
 ,DataIO.PostalCode= CASE WHEN (CHG.bAddressChange=1) THEN DataIO.PostalCode ELSE NULL END              
 ,DataIO.[State]= CASE WHEN (CHG.bAddressChange=1) THEN DataIO.[State] ELSE NULL END              
 ,DataIO.Gender= CASE WHEN (CHG.bGenderChange=1) THEN DataIO.Gender ELSE NULL END              
 ,DataIO.DOB= CASE WHEN (CHG.bDOBChange=1) THEN DataIO.DOB ELSE NULL END              
 ,DataIO.DOH= CASE WHEN (CHG.bDOHChange=1) THEN DataIO.DOH ELSE NULL END              
 ,DataIO.BenefitID1= CASE WHEN (CHG.bBenefit1Change=1) THEN DataIO.BenefitID1 ELSE NULL END              
 ,DataIO.BenefitID2= CASE WHEN (CHG.bBenefit2Change=1) THEN DataIO.BenefitID2 ELSE NULL END              
 ,DataIO.BenefitID3= CASE WHEN (CHG.bBenefit3Change=1) THEN DataIO.BenefitID3 ELSE NULL END              
 ,DataIO.BenefitID4= CASE WHEN (CHG.bBenefit4Change=1) THEN DataIO.BenefitID4 ELSE NULL END              
 ,DataIO.BenefitQualifyingDate1= CASE WHEN (CHG.bBenefit1Change=1) THEN DataIO.BenefitQualifyingDate1 ELSE NULL END              
 ,DataIO.BenefitQualifyingDate2= CASE WHEN (CHG.bBenefit2Change=1) THEN DataIO.BenefitQualifyingDate2 ELSE NULL END              
 ,DataIO.BenefitQualifyingDate3= CASE WHEN (CHG.bBenefit3Change=1) THEN DataIO.BenefitQualifyingDate3 ELSE NULL END              
 ,DataIO.BenefitQualifyingDate4= CASE WHEN (CHG.bBenefit4Change=1) THEN DataIO.BenefitQualifyingDate4 ELSE NULL END              
 ,DataIO.BenefitSelection1= CASE WHEN (CHG.bBenefit1Change=1) THEN DataIO.BenefitSelection1 ELSE NULL END                   
 ,DataIO.BenefitSelection2= CASE WHEN (CHG.bBenefit2Change=1) THEN DataIO.BenefitSelection2 ELSE NULL END                   
 ,DataIO.BenefitSelection3= CASE WHEN (CHG.bBenefit3Change=1) THEN DataIO.BenefitSelection3 ELSE NULL END                   
 ,DataIO.BenefitSelection4= CASE WHEN (CHG.bBenefit4Change=1) THEN DataIO.BenefitSelection4 ELSE NULL END                   
 ,DataIO.BenefitSelectionAmount1= CASE WHEN (CHG.bBenefit1Change=1) THEN DataIO.BenefitSelectionAmount1 ELSE NULL END                   
 ,DataIO.BenefitSelectionAmount2= CASE WHEN (CHG.bBenefit2Change=1) THEN DataIO.BenefitSelectionAmount2 ELSE NULL END                   
 ,DataIO.BenefitSelectionAmount3= CASE WHEN (CHG.bBenefit3Change=1) THEN DataIO.BenefitSelectionAmount3 ELSE NULL END                   
 ,DataIO.BenefitSelectionAmount4= CASE WHEN (CHG.bBenefit4Change=1) THEN DataIO.BenefitSelectionAmount4 ELSE NULL END                   
 ,DataIO.BenefitTermDate1= CASE WHEN (CHG.bBenefit1Change=1) THEN DataIO.BenefitTermDate1 ELSE NULL END                 
 ,DataIO.BenefitTermDate2= CASE WHEN (CHG.bBenefit2Change=1) THEN DataIO.BenefitTermDate2 ELSE NULL END                       
 ,DataIO.BenefitTermDate3= CASE WHEN (CHG.bBenefit3Change=1) THEN DataIO.BenefitTermDate3 ELSE NULL END                       
 ,DataIO.BenefitTermDate4= CASE WHEN (CHG.bBenefit4Change=1) THEN DataIO.BenefitTermDate4 ELSE NULL END                       
 ,DataIO.PlanCode1= CASE WHEN (CHG.bBenefit1Change=1) THEN DataIO.PlanCode1 ELSE NULL END                 
 ,DataIO.PlanCode2= CASE WHEN (CHG.bBenefit2Change=1) THEN DataIO.PlanCode2 ELSE NULL END                 
 ,DataIO.PlanCode3= CASE WHEN (CHG.bBenefit3Change=1) THEN DataIO.PlanCode3 ELSE NULL END                 
 ,DataIO.PlanCode4= CASE WHEN (CHG.bBenefit4Change=1) THEN DataIO.PlanCode4 ELSE NULL END                 
 ,DataIO.EffectiveDate=NULL                          
FROM                   
 DataIOeEnroll DataIO                  
INNER JOIN                   
 @EmployeeChanges CHG ON CHG.mapRecordID = DataIO.mapRecordID              
              
                  
                  
                  
                  