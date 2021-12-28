    --EXEC DBA.STAGETODBO                                                                                          
Create Procedure [stage].sp_CustomJobLogic_GBOPHB_S10_copy                                                                                                                                        
      (                                                                                                                                              
       @intClientID    as int,                                                                                                                                               
       @intJobID      as int,                                                                                                                                            
       @intSystemID  as int,                                                                                                                                            
       @intJobRunLogID  as int,                                                                                                                                            
       @intTestMode    as int,                                                                                                                                              
       @intAuditMode    as int,                                                                                                                                              
       @intTrackChanges as int                                                                                                                                              
      )                                                                                                                                              
                                                                                                                                            
As                                                                                       
                                                                                              
/******************************************************************                                                                                              
Purpose :                                                                   
Update S10 Fields                                                    
                                                                                            
Returns : None                                                                                              
                                                                                              
Authors : Gaye Finn 08/01/2012                                                                               
                                                                                              
History:                                                                                               
                                                        
                                                                                           
Notes:                                                                                                
                                                                                              
*******************************************************************/                                                                                              
                                                                                              
                                                                                              
 Declare @intError int                                                                                                                                          
 Declare @varMessage varchar(255)                                                           
 Declare @varSPName varchar(50)                                      
                                   
 Declare @varStoredProc varchar(200)                                                                
 Declare @varLogMsg  varchar(500)                                                                                     
 Declare @varDWGroupID varchar(20)                                                                                                 
 Declare @key   varchar(30)                                           
 Declare @DetailRecords int                                      
 DECLARE @iRowCount INT                                               
/*                                                                                              
 DECLARE @intClientID  int                                       
 DECLARE @intJobID   int                                       
 DECLARE @intJobRunLogID  int                                                         DECLARE @intTestMode  int                                                                                           
 DECLARE @intAuditMode  int                                                                                              
 DECLARE @intTrackChanges int                                                                                              
                                                             
 SET  @intClientID  = 7024                                                                                             
 SET  @intJobID    = 2407                                                                                        
 SET  @intJobRunLogID  = -1                                                                               
 SET  @intTestMode   = 0                                                                                           
 SET  @intAuditMode  = 0                                                                                              
 SET  @intTrackChanges = 1                                                                                 
*/                                                                                              
                                                                                                                                  
                                           
BEGIN TRY                                                     
                                                                                
SET @varStoredProc = 'sp_CustomJobLogic_GBOPHB_S10'                                                                                                                                          
                                                     
                                                     
                                                     
                                                     
                                                     
                                                                                                   
--UPDATE Demo Information --                                                                               
                                        
UPDATE DataIOESO                                     
 SET                                        
 [PolicyNumber]='00128890',                                         
 [Division]='0001',                                         
 [Service]='PCV',                                         
 [SSN]=REPLACE([ME].[SSN],'-',''),                                         
 [SSNType]='SSN',                                         
 [FirstName]=[ME].[NameFirst],                                         
 [MiddleInitial]=LEFT([ME].[NameMiddle],1),                                         
 [LastName]=[ME].[NameLast],                                         
 [HomePhone]=[ME].[HomePhone],                                         
 [WorkPhone]=[ME].[WorkPhone],                   
 [StreetAddress1]=[ME].[Address1],                                         
 [StreetAddress2]=[ME].[Address2],         
 [City]=[ME].[City],                                         
 [State]=[ME].[State],                                         
 [ZipCode]=[ME].[Zip],                             
 [Country]=[ME].[Country],                          
 [Gender]=[ME].[GenderCode],                                         
 [BirthDate]=CONVERT(VARCHAR(20),ME.BirthDate,101),                                         
 [HireDate]=CONVERT(VARCHAR(20),ME.HireDate,101),                                          
 [Salary]=CAST([SA].[SalaryValue] AS DECIMAL(18,0)),                                          
 [SalaryMode]='1',                                        
 [MiscField1]=CLO.LocationName,                     
 [Class] = ME.ClassCode,                 
 [Event] =         
         
 CASE            
         
  /* Employment Termination - "T" */             
  WHEN             
  (ME.EmploymentStatusCode=0 AND             
   ME.TerminationDate BETWEEN DATEADD(DAY,-72, GETDATE()) AND GETDATE() AND            
   MA.TerminationReason=1 AND            
  (MC8.mapRecordID IS NOT NULL OR MC110.mapRecordID IS NOT NULL))            
  THEN 'T'            
         
  /* Retirement Basic- "R-B" */               
 WHEN             
  (ME.EmploymentStatusCode = 3            
  AND            
  ME.RetirementDate BETWEEN DATEADD(DAY,-72, GETDATE()) AND GETDATE()            
  AND            
  MC8.mapRecordID IS NOT NULL             
  AND            
  (ME.ClassCode=85032  OR (ME.ClassCode<> 85032 AND CAST(MC105.ChoiceAmt1 AS DECIMAL(18,0)) < CAST(MC8.ChoiceAmt1 AS DECIMAL(18,0)))))            
            
  THEN 'R-B'          
          
  /* Retirement Optional- "R-O" */           
              
 WHEN            
  (ME.EmploymentStatusCode = 3            
  AND            
  ME.RetirementDate BETWEEN DATEADD(DAY,-72, GETDATE()) AND GETDATE()            
  AND            
  (MC8.mapRecordID IS NULL AND MC110.mapRecordID IS NOT NULL))            
  THEN 'R-O'            
              
 /* Ineligible Employee All - "I-EA" */                     
  WHEN            
  (ME.EmploymentStatusCode = 1            
  AND            
  ME.ClassCode =85032            
  AND            
  (MC8.mapRecordID IS NOT NULL OR MC110.mapRecordID IS NOT NULL))            
  THEN 'I-EA'            
          
 /* Ineligible Employee Basic - "I-EB" */                   
  WHEN             
  (ME.EmploymentStatusCode = 1 AND            
  ME.ClassCode =84746 AND            
  (MC8.mapRecordID IS NOT NULL OR MC6.mapRecordID IS NOT NULL))            
  THEN 'I-EB'            
         
  /* Ineligible Employee Optional- "I-EA" */                    
  WHEN             
  (ME.EmploymentStatusCode = 1            
  AND            
  ME.ClassCode NOT IN (84746,85032)            
  AND            
  (MC110.mapRecordID IS NOT NULL )) THEN 'I-EO'            
          
   /* Divorce Spouse Basic- "V-SB" */               
  WHEN             
  (ME.EmploymentStatusCode = 1            
  AND            
  ME.ClassCode <> 85032            
  AND            
  (MC119.mapRecordID IS NOT NULL))            
  THEN 'V-SB'              
          
/* Divorce Spouse Optioal- "V-SO" */                
  WHEN (ME.EmploymentStatusCode = 1            
  AND            
  ME.ClassCode <> 85032            
  AND            
  (MC111.mapRecordID IS NOT NULL AND MC119.mapRecordID IS NULL))            
  THEN 'V-SO'             
          
/* Ineligible Child Basic - "I-CB" */                  
  WHEN(ME.EmploymentStatusCode = 1            
  AND            
  ME.ClassCode <> 85032            
  AND            
  (MC9.mapRecordID IS NOT NULL)) THEN 'I-CB'            
          
/* Ineligible Child Optional - "I-CO" */               
  WHEN             
  (ME.EmploymentStatusCode = 1            
  AND            
  ME.ClassCode <> 85032            
  AND            
  (MC9.mapRecordID IS NULL AND MC151.mapRecordID IS NOT NULL))            
THEN 'I-CO'            
 ELSE NULL         
 END                                         
 FROM                                        
 DataIOESO ESO                                          
 INNER JOIN DataIOMember ME ON ESO.MemberID = ME.MemberID AND ME.mapJobID=@intJobID                                         
 LEFT JOIN DataIOMemberAdditionalInfo MA ON ME.MemberID=MA.MemberID AND ME.mapJobID  = MA.mapJobID                                         
 LEFT JOIN DataIOClientLocation CLO  ON ME.LocationCode2 = CLO.LocationID AND ME.mapJobID  = CLO.mapJobID                                         
 LEFT JOIN DataIOSalary SA ON ME.MemberID = SA.MemberID  AND ME.mapJobID  = SA.mapJobID AND SA.mapErrorCode IS NULL AND SA.SalaryName='annualSalary'                                        
 LEFT JOIN DataIOMemberCoverage MC8            
ON MC8.MemberID = ME.MemberID  AND ME.mapJobID  = MC8.mapJobID AND MC8.mapErrorCode IS NULL AND MC8.BenefitID=8  AND MC8.ElectionTypeCode NOT IN (54,55) AND MC8.CoverageEndDate  BETWEEN DATEADD(DAY,-72, GETDATE()) AND GETDATE()            
LEFT JOIN DataIOMemberCoverage MC110            
ON MC110.MemberID = ME.MemberID  AND ME.mapJobID  = MC110.mapJobID AND MC110.mapErrorCode IS NULL AND MC110.BenefitID=110  AND MC110.ElectionTypeCode NOT IN (54,55) AND MC110.CoverageEndDate BETWEEN DATEADD(DAY,-72, GETDATE()) AND GETDATE()              
  
   
LEFT JOIN DataIOMemberCoverage MC105            
ON MC105.MemberID = ME.MemberID  AND ME.mapJobID  = MC105.mapJobID AND MC105.mapErrorCode IS NULL AND MC105.BenefitID=105 AND ISNULL(MC105.CoverageEndDate, '12/31/2099') >  MC8.CoverageEndDate            
LEFT JOIN DataIOMemberCoverage MC6            
ON MC6.MemberID = ME.MemberID  AND ME.mapJobID  = MC6.mapJobID AND MC6.mapErrorCode IS NULL AND MC6.BenefitID=6  AND MC6.ElectionTypeCode NOT IN (54,55) AND MC6.CoverageEndDate BETWEEN DATEADD(DAY,-72, GETDATE()) AND GETDATE()            
LEFT JOIN DataIOMemberCoverage MC119            
ON MC119.MemberID = ME.MemberID  AND ME.mapJobID  = MC119.mapJobID AND MC119.mapErrorCode IS NULL AND MC119.BenefitID=119  AND MC119.ElectionTypeCode IN (23,105) AND MC119.CoverageEndDate BETWEEN DATEADD(DAY,-72, GETDATE()) AND GETDATE() AND MC119.TerminationDate IS NOT NULL            
LEFT JOIN DataIOMemberCoverage MC111            
ON MC111.MemberID = ME.MemberID  AND ME.mapJobID  = MC111.mapJobID AND MC111.mapErrorCode IS NULL AND MC111.BenefitID=111  AND MC111.ElectionTypeCode IN (23,105) AND MC111.CoverageEndDate BETWEEN DATEADD(DAY,-72, GETDATE()) AND GETDATE() AND MC111.TerminationDate IS NOT NULL            
LEFT JOIN DataIOMemberCoverage MC9            
ON MC9.MemberID = ME.MemberID  AND ME.mapJobID  = MC9.mapJobID AND MC9.mapErrorCode IS NULL AND MC9.BenefitID=9  AND MC9.ElectionTypeCode NOT IN (54,55) AND MC9.CoverageEndDate BETWEEN DATEADD(DAY,-72, GETDATE()) AND GETDATE()            
LEFT JOIN DataIOMemberCoverage MC151            
ON MC151.MemberID = ME.MemberID  AND ME.mapJobID  = MC151.mapJobID AND MC151.mapErrorCode IS NULL AND MC151.BenefitID=151  AND MC151.ElectionTypeCode NOT IN (54,55) AND MC151.CoverageEndDate BETWEEN DATEADD(DAY,-72, GETDATE()) AND GETDATE()            
              
WHERE                                         
ESO.mapJobID = @intJobID                                        
                                        
                                        
SET @iRowCount = @@ROWCOUNT                                                                                
SET @varLogMsg = @varLogMsg + '(Rows Affected:' + CAST(@iRowCount AS VARCHAR) + ')'                                                          
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                              
                                        
                           
              
              
              
UPDATE DataIOESO                                     
SET                                        
[TerminationDate]=        
 CASE         
  WHEN ESO.[Event]='T' THEN CONVERT(VARCHAR(20),ME.TerminationDate,101)        
  WHEN ESO.[Event] IN ('R-B','R-O') THEN CONVERT(VARCHAR(20),ME.RetirementDate,101)        
 END,         
                        
[EmployeeBasicLIFECoverage]=        
 CASE         
  WHEN ESO.[Event]='R-B' THEN         
  CASE WHEN (CAST(MC105.ChoiceAmt1 AS DECIMAL(18,0)) < CAST(MC8.ChoiceAmt1 AS DECIMAL(18,0))) THEN        
  CAST(MC8.ChoiceAmt1 AS DECIMAL(18,0))-CAST(MC105.ChoiceAmt1 AS DECIMAL(18,0))        
  ELSE        
  CAST(MC8.ChoiceAmt1 AS DECIMAL(18,0))        
  END        
  WHEN ESO.[Event] IN ('I-EA','I-EB','T') THEN MC8.ChoiceAmt1        
 END,                         
[EmployeeBasicLIFEEffectiveDate]=        
 CASE         
  WHEN ESO.[Event]='T' THEN CONVERT(VARCHAR(20),ISNULL(MC8.CoverageBeginDate,MC110.CoverageBeginDate) ,101)         
  WHEN ESO.[Event] ='R-B' THEN CONVERT(VARCHAR(20),MC8.CoverageBeginDate ,101)         
WHEN ESO.[Event] ='R-O' THEN CONVERT(VARCHAR(20),MC110.CoverageBeginDate ,101)         
  WHEN ESO.[Event] ='I-EA' THEN CONVERT(VARCHAR(20),ISNULL(MC8.CoverageBeginDate,MC110.CoverageBeginDate),101)          
  WHEN ESO.[Event] ='I-EB' THEN CONVERT(VARCHAR(20),ISNULL(MC8.CoverageBeginDate,MC6.CoverageBeginDate),101)          
  WHEN ESO.[Event] ='I-EO' THEN CONVERT(VARCHAR(20),MC110.CoverageBeginDate,101)          
  WHEN ESO.[Event] ='V-SB' THEN CONVERT(VARCHAR(20),MC119.CoverageBeginDate,101)          
  WHEN ESO.[Event] ='V-SO' THEN CONVERT(VARCHAR(20),MC111.CoverageBeginDate,101)          
  WHEN ESO.[Event] ='I-CB' THEN CONVERT(VARCHAR(20),MC9.CoverageBeginDate ,101)         
  WHEN ESO.[Event] ='I-CO' THEN CONVERT(VARCHAR(20),MC151.CoverageBeginDate  ,101)        
 END,         
[EmployeeBasicLIFELossofCoverageDate]=        
 CASE         
  WHEN ESO.[Event]='T' THEN CONVERT(VARCHAR(20),ISNULL(MC8.CoverageEndDate,MC110.CoverageEndDate),101)          
  WHEN ESO.[Event] ='R-B' THEN CONVERT(VARCHAR(20),MC8.CoverageEndDate,101)          
  WHEN ESO.[Event] ='R-O' THEN CONVERT(VARCHAR(20),MC110.CoverageEndDate ,101)         
  WHEN ESO.[Event] ='I-EA' THEN CONVERT(VARCHAR(20),ISNULL(MC8.CoverageEndDate,MC110.CoverageEndDate) ,101)         
  WHEN ESO.[Event] ='I-EB' THEN CONVERT(VARCHAR(20),ISNULL(MC8.CoverageEndDate,MC6.CoverageEndDate) ,101)         
  WHEN ESO.[Event] ='I-EO' THEN CONVERT(VARCHAR(20),MC110.CoverageEndDate ,101)         
  WHEN ESO.[Event] ='V-SB' THEN CONVERT(VARCHAR(20),MC119.CoverageEndDate ,101)         
  WHEN ESO.[Event] ='V-SO' THEN CONVERT(VARCHAR(20),MC111.CoverageEndDate  ,101)        
  WHEN ESO.[Event] ='I-CB' THEN CONVERT(VARCHAR(20),MC9.CoverageEndDate ,101)         
  WHEN ESO.[Event] ='I-CO' THEN CONVERT(VARCHAR(20),MC151.CoverageEndDate  ,101)        
 END,         
[EmployeeBasicADDCoverage]=        
 CASE       
  WHEN ESO.[Event] IN ('I-EA','I-EB') AND MC6.CoverageEndDate IS NOT NULL THEN [MC6].[ChoiceAmt1]      
  WHEN ESO.[Event] IN ('T','R-B')  THEN [MC6].[ChoiceAmt1]        
 END,         
[EmployeeVolLIFECurrentElection]=        
 CASE         
 WHEN ESO.[Event] IN ('I-EA') AND MC110.CoverageEndDate IS NOT NULL THEN [MC110].[ChoiceAmt1]       
  WHEN ESO.[Event] IN ('T','R-B','R-O','I-EA','I-EO')  THEN [MC110].[ChoiceAmt1]        
 END,                                   
[EmployeeVolADDCurrentElection]=        
 CASE         
   WHEN ESO.[Event] IN ('I-EA') AND MC7.CoverageEndDate IS NOT NULL THEN [MC7].[ChoiceAmt1]    
  WHEN ESO.[Event] IN ('T','R-B','R-O','I-EO')  THEN [MC7].[ChoiceAmt1]        
 END,                              
[SpouseVolLIFECurrentElection]=        
 CASE       
  WHEN ESO.[Event] IN ('I-EA') AND MC111.CoverageEndDate IS NOT NULL THEN [MC111].[ChoiceAmt1]      
  WHEN ESO.[Event] IN ('T','R-B','R-O','I-EA','I-EO','V-SB','V-SO')  THEN [MC111].[ChoiceAmt1]        
 END,        
[ChildVolLIFECurrentElection]=        
 CASE    
 WHEN ESO.[Event] IN ('I-EA','V-SO','V-SB','I-CB') AND MC151.CoverageEndDate IS NOT NULL THEN [MC151].[ChoiceAmt1]        
  WHEN ESO.[Event] IN ('T','R-B','R-O','I-EA','I-EO','I-CO')  THEN [MC151].[ChoiceAmt1]       
 END,        
[MiscField2]=        
 CASE    
  WHEN ESO.[Event] IN ('I-EA','I-EB') AND MC119.CoverageEndDate IS NOT NULL THEN [MC119].[ChoiceAmt1]        
  WHEN ESO.[Event] IN ('T','R-B','I-EA','V-SB')  THEN [MC119].[ChoiceAmt1]        
 END,        
[MiscField3] =        
 CASE   
 WHEN ESO.[Event] IN ('V-SB','I-EA','I-EB') AND MC9.CoverageEndDate IS NOT NULL  THEN [MC9].[ChoiceAmt1]             
 WHEN ESO.[Event] IN ('T','R-B','I-CB')  THEN [MC9].[ChoiceAmt1]        
 END,        
[MiscField100] = ESO.[Event]                                                                                                                                           
        
          
FROM                                        
DataIOESO ESO                                          
INNER JOIN DataIOMember ME ON ESO.MemberID = ME.MemberID AND ME.mapJobID=@intJobID                                         
                                 
LEFT JOIN DataIOMemberCoverage MC8            
ON MC8.MemberID = ME.MemberID  AND ME.mapJobID  = MC8.mapJobID AND MC8.mapErrorCode IS NULL AND MC8.BenefitID=8       
LEFT JOIN DataIOMemberCoverage MC110            
ON MC110.MemberID = ME.MemberID  AND ME.mapJobID  = MC110.mapJobID AND MC110.mapErrorCode IS NULL AND MC110.BenefitID=110                
      
LEFT JOIN DataIOMemberCoverage MC105            
ON MC105.MemberID = ME.MemberID  AND ME.mapJobID  = MC105.mapJobID AND MC105.mapErrorCode IS NULL AND MC105.BenefitID=105 AND ISNULL(MC105.CoverageEndDate, '12/31/2099') >  MC8.CoverageEndDate            
LEFT JOIN DataIOMemberCoverage MC6            
ON MC6.MemberID = ME.MemberID  AND ME.mapJobID  = MC6.mapJobID AND MC6.mapErrorCode IS NULL AND MC6.BenefitID=6       
LEFT JOIN DataIOMemberCoverage MC119            
ON MC119.MemberID = ME.MemberID  AND ME.mapJobID  = MC119.mapJobID AND MC119.mapErrorCode IS NULL AND MC119.BenefitID=119        
LEFT JOIN DataIOMemberCoverage MC111            
ON MC111.MemberID = ME.MemberID  AND ME.mapJobID  = MC111.mapJobID AND MC111.mapErrorCode IS NULL AND MC111.BenefitID=111        
LEFT JOIN DataIOMemberCoverage MC9            
ON MC9.MemberID = ME.MemberID  AND ME.mapJobID  = MC9.mapJobID AND MC9.mapErrorCode IS NULL AND MC9.BenefitID=9        
LEFT JOIN DataIOMemberCoverage MC151            
ON MC151.MemberID = ME.MemberID  AND ME.mapJobID  = MC151.mapJobID AND MC151.mapErrorCode IS NULL AND MC151.BenefitID=151       
LEFT JOIN DataIOMemberCoverage MC7            
ON MC7.MemberID = ME.MemberID  AND ME.mapJobID  = MC7.mapJobID AND MC7.mapErrorCode IS NULL AND MC7.BenefitID=7        
WHERE    
ESO.mapJobID  =@intJobID        
END TRY                                          
                                          
BEGIN CATCH                                                                                                                                       
                                                                                      
                                                                                            
                                                                                               
                                                                                            
      --Get the SP Name from the SysObjects Table                                                                                            
   SELECT @varSPName = Name FROM SysObjects WHERE ID = @@PROCID                                                                                   
                                                                                            
   -- Store the Error Message in the var                                                                                            
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)                                                                                
   
    
      
        
          
      
                                                                                               
   --This will Raise the Error with the SP Name :: Error Message Set Above                                                                                   
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                                                                                            
                                                    
   /*************************************************************************                                                                                            
    Log Error and Conclude Job Logging to mapDataProcessorMonitor                                 *************************************************************************/                                                                       
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0                                                                                            
                                                                         
                                           
   RAISERROR(@varMessage, 16, 1)                                                           
                                                                                  
 END CATCH
go
dba.stagetodbo
go
