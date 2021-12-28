Create Procedure Stage.sp_CustomJobLogic_UnitedRefrigeration_S10 (                          
 @intClientID  int,                          
 @intJobID   int,                          
 @intSystemID  int,                          
 @intJobRunLogID  int,                          
 @intTestMode  int,                          
 @intAuditMode  int,                          
 @intTrackChanges int)                          
As                                
/******************************************************************                          
Purpose : Update S10 Fields for Job 3247                          
                          
Returns : None                          
                          
Authors : Sean Macklin 18-Dec-2013                          
                          
History:  Seamus Cunningham 21-Feb-2014                          
                          
Notes: 10-Mar-2014 QC:189658                        
  Add Varaible dateDaysToSend                          
  Add calls to LogDataProcessorState                          
  update Event Case statment                                  -- As per ISD v.2014.02                          
  update SA.SalaryName selection to = 'BenefitBaseSalary'     -- As per ISD v.2014.02                          
  Change #SalHist to Select Distinct                        
  Add line to Drop Table #SalHist                        
  update TerminationDate always use the last day of the month -- As per ISD v.2014.03                        
  update Event Case statment                                  -- As per ISD v.2014.03                    
      
  --------------------------    
  02-Apr-2014 QC:189658:               
  Fix #SalHist - Change H to H2 - this was causing a duplicate                  
  Update Case Statement to match ISD v.2014.06    
  Remove ME.TerminationDate from -72 day logic    
    
  --------------------------  
  -- As per ISD v.2014.07 <QC:189658>    
  --If MC.CoverageBeginDate is > MC.CoverageEndDate, do not send on file.                   
    
-- EXEC DBA.StageToDBO                        
*******************************************************************/                          
                          
Begin                          
                          
 Declare @intError int                          
 Declare @varMessage VarChar(255)                          
 Declare @varSPName VarChar(50)                          
                          
-- Declare @varStoredProc VarChar(200)                          
 Declare @varLogMsg VarChar(500)                          
 Declare @varDWGroupID VarChar(20)                          
 Declare @key VarChar(30)                          
 Declare @DetailRecords int                          
 Declare @iRowCount INT                          
 Declare @intFullFile Bit                          
 Declare @NullDate VarChar(10)                          
 Declare @intArchiveID int                          
 Declare @vcRegValue varchar(255)                          
                          
 /*                          
 DECLARE @intClientID int                          
 DECLARE @intJobID int                               
 DECLARE @intJobRunLogID int                          
 DECLARE @intTestMode int                          
 DECLARE @intAuditMode int                          
 DECLARE @intTrackChanges int                          
                          
 Set @intClientID = 7041                          
 Set @intJobID = 3247                          
 Set @intJobRunLogID = -1                          
 Set @intTestMode = 0                          
 Set @intAuditMode = 0                          
 Set @intTrackChanges = 1                          
 */                          
                           
 Begin Try                          
                          
  Set @varSPName = 'sp_CustomJobLogic_UnitedRefrigeration_S10'                          
                          
  --------------------------------------------------------------------------------------                          
  SET @varLogMsg = 'Begin: sp_CustomJobLogic_UnitedRefrigeration_S10 ver:04-03-2014' -- MM-DD-YYYY                        
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                          
  --------------------------------------------------------------------------------------                          
                            
  -----------------------------------------------------------------------------                          
  -- Individuals with a termination date or CoverageEndDate older than 72 days                        
  -- will not be sent on the file.                          
  Declare @dateDaysToSend DateTime = DateAdd (Day,-72, GetDate())         
  -----------------------------------------------------------------------------                          
                          
  Exec sp_mapGetDBRegValue @intClientID, @intJobID, 'RestoreArchiveFromLoadLogID', @vcRegValue Output                          
                            
  Set @intArchiveID = @vcRegValue                          
                          
  Set @intFullFile = Case When @intArchiveId = -1 Then 1 Else 0 End                          
                            
  Set @NullDate = Case When @intFullFile = 1 Then '01/01/9999' Else '01/01/1900' End                
                            
  --------------------------------------------------------------------------------------                          
  SET @varLogMsg = 'Full File Mode: '  + Cast(@intFullFile As VarChar)                                          
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                          
  --------------------------------------------------------------------------------------                            
                          
--------------------------------------                  
-- Updated change H to H2                 
--------------------------------------                                  
Select Distinct H.MemberID, H.Salary                               
Into #SalHist                          
From ArchiveDataIOESOHistory H                          
Where H.mapJobId = @intJobID                                
   And H.Salary Is Not Null                               
   And H.mapArchiveEndLogID = (Select Top 1 H2.mapArchiveEndLogID  --H2                       
        From ArchiveDataIOESOHistory H2                          
        Where H2.mapJobId = H.mapJobId                          
        And H2.MemberId = H.MemberId                          
        And H2.Salary Is Not Null                              
  Order By H2.mapArchiveEndLogID Desc)                             --H2                   
                                   
 --------------------------------------------------------------------------------------                           
  SET @varLogMsg = 'Completed: Create Temp Salary History, Rowcount: ' + Cast(@@ROWCOUNT As VarChar)                          
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                          
  --------------------------------------------------------------------------------------                          
                          
  Update DataIOESO                          
   Set PolicyNumber = '00299852',                          
    Division = '0001',                          
    Service = 'PCV',                          
    SSN = Replace (ME.SSN,'-',''),                          
    SSNType = 'SSN',                          
    FirstName = Upper(ME.NameFirst),                          
    MiddleInitial = Upper(Left(ME.NameMiddle,1)),                          
    LastName = Upper(ME.NameLast),                          
    HomePhone = Replace (ME.HomePhone,'/','-'),                          
    StreetAddress1 = Upper(ME.Address1),                           
    StreetAddress2 = Upper(ME.Address2),                          
    City = Upper(ME.City),                        
    [State] = Upper(ME.[State]),                          
    ZipCode = Upper(Left(ME.Zip,5)),                          
    Country = Upper(ME.Country),                          
    Gender = ME.GenderCode,                          
    BirthDate = Convert(VarChar(20),ME.BirthDate,101),                          
    HireDate = Convert(VarChar(20),ME.HireDate,101),                          
    Salary = Cast(IsNull (SA.SalaryValue,SH.Salary) As Decimal(18,0)),                          
    SalaryMode = '1',                          
    TerminationDate = Convert(VarChar(20),Case                          
         When MC79916.CoverageEndDate Is Not Null Then DATEADD(s,-1,DATEADD(mm, DATEDIFF(m,0,MC79916.CoverageEndDate)+1,0))                          
         When MC79917.CoverageEndDate Is Not Null Then DATEADD(s,-1,DATEADD(mm, DATEDIFF(m,0,MC79917.CoverageEndDate)+1,0))                          
         When MC79380.CoverageEndDate Is Not Null Then DATEADD(s,-1,DATEADD(mm, DATEDIFF(m,0,MC79380.CoverageEndDate)+1,0))                          
         When MC79381.CoverageEndDate Is Not Null Then DATEADD(s,-1,DATEADD(mm, DATEDIFF(m,0,MC79381.CoverageEndDate)+1,0))                          
         When MC79382.CoverageEndDate Is Not Null Then DATEADD(s,-1,DATEADD(mm, DATEDIFF(m,0,MC79382.CoverageEndDate)+1,0))                          
         When MC79375.CoverageEndDate Is Not Null Then DATEADD(s,-1,DATEADD(mm, DATEDIFF(m,0,MC79375.CoverageEndDate)+1,0))                          
         When MC79376.CoverageEndDate Is Not Null Then DATEADD(s,-1,DATEADD(mm, DATEDIFF(m,0,MC79376.CoverageEndDate)+1,0))                          
         When MC79378.CoverageEndDate Is Not Null Then DATEADD(s,-1,DATEADD(mm, DATEDIFF(m,0,MC79378.CoverageEndDate)+1,0))                          
         End,101),                          
    EmployeeBasicLIFECoverage = Cast(MC79916.ChoiceAmt1 As Decimal(18,0)) ,                          
    EmployeeVolLIFECurrentElection = Cast(MC79375.ChoiceAmt1 As Decimal(18,0)),                          
    EmployeeBasicADDCoverage = Cast(MC79917.ChoiceAmt1 As Decimal(18,0)),                          
    EmployeeVolADDCurrentElection = Cast(MC79380.ChoiceAmt1 As Decimal(18,0)),                          
    SpouseVolLIFECurrentElection = Cast(MC79376.ChoiceAmt1 As Decimal(18,0)),                          
    SpouseVolADDCurrentElection = Cast(MC79381.ChoiceAmt1 As Decimal(18,0)),                          
    ChildVolLIFECurrentElection = Cast(MC79378.ChoiceAmt1 As Decimal(18,0)),                          
    ChildVolADDCurrentElection = Cast(MC79382.ChoiceAmt1 As Decimal(18,0)),                          
             
    ------------------------------------------------------------------------            
    -- From Logic Tab of ISD v.2014.06 <QC:189658>                          
    -- Begin            
    [Event] = Case                        
    --------------------------------------------------------------------------------------            
    When ME.EmploymentStatusCode in (0,1)                      
    And MA.TerminationReason In (1,6,7,8,9,10,11,12,13,14,15,16,18,19,21,22,27,28,29,30,31)                        
    And Convert (VarChar,MC79916.TerminationDate,112) <> '99991231'   Then 'T'                        
    --------------------------------------------------------------------------------------            
    --------------------------------------------------------------------------------------                     
    When ME.EmploymentStatusCode in (0,1) And MA.TerminationReason = 4 Then                        
    Case             
        When   MC79380.MemberID Is Not Null            
        or MC79381.MemberID Is Not Null                        
        or MC79382.MemberID Is Not Null                        
        or MC79375.MemberID Is Not Null                                
        or MC79376.MemberID Is Not Null                                
        or MC79378.MemberID Is Not Null         Then 'D'            
        When @intFullFile = 1 Then ''                                      
        Else Null                                      
    End                                      
    --------------------------------------------------------------------------------------                           
    --------------------------------------------------------------------------------------                       
    When ME.EmploymentStatusCode in (0,1)             
    And MA.TerminationReason = 2           Then 'R'            
    --------------------------------------------------------------------------------------                          
    --------------------------------------------------------------------------------------                        
    When ME.EmploymentStatusCode in (0,1)             
    And MA.TerminationReason = 24           Then 'T'                       
    --------------------------------------------------------------------------------------                                         
    --------------------------------------------------------------------------------------                                
    When ME.EmploymentStatusCode = 1              
    And (MC79916.ElectionTypeCode In (112)                              
    or MC79917.ElectionTypeCode In (112)                             
    or MC79380.ElectionTypeCode In (112)                              
    or MC79381.ElectionTypeCode In (112)              
    or MC79375.ElectionTypeCode In (112)                               
    or MC79376.ElectionTypeCode In (112)                          
    or MC79378.ElectionTypeCode In (112)                           
    or MC79382.ElectionTypeCode In (112))         Then 'I'                    
    --------------------------------------------------------------------------------------             
    --------------------------------------------------------------------------------------                                          
    When ME.EmploymentStatusCode = 1                
    And (MC79375.ElectionTypeCode In ( 4,23,103,105)                                
    or MC79376.ElectionTypeCode In ( 4,23,103,105))       Then 'V'                                
    --------------------------------------------------------------------------------------                      
    --------------------------------------------------------------------------------------                                                   
    When ME.EmploymentStatusCode = 1                                
    And (MC79378.ElectionTypeCode In (5,47,109)                                
    or MC79382.ElectionTypeCode In (5,47,109))        Then 'I'                        
    --------------------------------------------------------------------------------------               
    --------------------------------------------------------------------------------------              
    When @intFullFile = 1 Then ''                                
    Else Null                                
    End            
    -- END             
    -- From Logic Tab of ISD v.2014.06 <QC:189658>            
    --------------------------------------------------------------------------------------               
                           
  From DataIOESO ESO                                  
  Inner Join DataIOMember ME                                  
   On ESO.MemberID = ME.MemberID                                  
   And ME.mapJobID = ESO.mapJobID                                  
  Left Join DataIOMemberAdditionalInfo MA                                  
   On ME.MemberID = MA.MemberID                          
   And ME.mapJobID = MA.mapJobID                                  
  Left Join DataIOSalary SA                                  
   On ME.MemberID = SA.MemberID                                  
   And ME.mapJobID = SA.mapJobID                                  
   And SA.mapErrorCode is Null                                  
   ----------------------------------------------------------------                            
   --  And SA.SalaryName='AnnualSalary'                              
   And SA.SalaryName='BenefitBaseSalary' -- As per ISD v.2014.02      <QC:189658>                        
   ----------------------------------------------------------------   
  
   -----------------------------------------------------------------------   
   -- As per ISD v.2014.07          <QC:189658>      
   --If MC.CoverageBeginDate is > MC.CoverageEndDate, do not send on file.  
   -----------------------------------------------------------------------   
                                 
  Left Join DataIOMemberCoverage MC79916                                
   On MC79916.MemberID = ESO.MemberID                                
   And MC79916.mapJobID = ESO.mapJobID                                 
   And MC79916.mapErrorCode is Null                                
   And IsNull (MC79916.CoverageEndDate, @NullDate) >= @dateDaysToSend   
   And IsNull (MC79916.CoverageEndDate,'01/01/9999') >= IsNull(MC79916.CoverageBeginDate,'01/01/9999') -- As per ISD v.2014.07  
   And MC79916.PlanID = 79916    
                                 
  Left Join DataIOMemberCoverage MC79917                                
   On MC79917.MemberID = ESO.MemberID                                
   And MC79917.mapJobID = ESO.mapJobID                                 
   And MC79917.mapErrorCode is Null                                
   And IsNull (MC79917.CoverageEndDate, @NullDate) >= @dateDaysToSend   
   And IsNull (MC79917.CoverageEndDate,'01/01/9999') >= IsNull(MC79917.CoverageBeginDate,'01/01/9999') -- As per ISD v.2014.07  
   And MC79917.PlanID = 79917       
                              
  Left Join DataIOMemberCoverage MC79380                                
   On MC79380.MemberID = ESO.MemberID                                
   And MC79380.mapJobID = ESO.mapJobID                                 
   And MC79380.mapErrorCode is Null                                
   And IsNull (MC79380.CoverageEndDate, @NullDate) >= @dateDaysToSend    
   And IsNull (MC79380.CoverageEndDate,'01/01/9999') >= IsNull(MC79380.CoverageBeginDate,'01/01/9999') -- As per ISD v.2014.07  
   And MC79380.PlanID = 79380    
                                 
  Left Join DataIOMemberCoverage MC79381                                
   On MC79381.MemberID = ESO.MemberID                                
   And MC79381.mapJobID = ESO.mapJobID             
   And MC79381.mapErrorCode is Null                                
   And IsNull (MC79381.CoverageEndDate, @NullDate) >= @dateDaysToSend        
   And IsNull (MC79381.CoverageEndDate,'01/01/9999') >= IsNull(MC79381.CoverageBeginDate,'01/01/9999') -- As per ISD v.2014.07  
   And MC79381.PlanID = 79381    
                                 
  Left Join DataIOMemberCoverage MC79382                                
   On MC79382.MemberID = ESO.MemberID                                
   And MC79382.mapJobID = ESO.mapJobID                                 
   And MC79382.mapErrorCode is Null                                
   And IsNull (MC79382.CoverageEndDate, @NullDate) >= @dateDaysToSend    
   And IsNull (MC79382.CoverageEndDate,'01/01/9999') >= IsNull(MC79382.CoverageBeginDate,'01/01/9999') -- As per ISD v.2014.07  
   And MC79382.PlanID = 79382                                
     
  Left Join DataIOMemberCoverage MC79375                                
   On MC79375.MemberID = ESO.MemberID                                
   And MC79375.mapJobID = ESO.mapJobID                                 
   And MC79375.mapErrorCode is Null                                
   And IsNull (MC79375.CoverageEndDate, @NullDate) >= @dateDaysToSend     
   And IsNull (MC79375.CoverageEndDate,'01/01/9999') >= IsNull(MC79375.CoverageBeginDate,'01/01/9999') -- As per ISD v.2014.07  
   And MC79375.PlanID = 79375                                
     
  Left Join DataIOMemberCoverage MC79376                                
   On MC79376.MemberID = ESO.MemberID                               
   And MC79376.mapJobID = ESO.mapJobID                                 
   And MC79376.mapErrorCode is Null                                
   And IsNull (MC79376.CoverageEndDate, @NullDate) >= @dateDaysToSend    
   And IsNull (MC79376.CoverageEndDate,'01/01/9999') >= IsNull(MC79376.CoverageBeginDate,'01/01/9999') -- As per ISD v.2014.07  
   And MC79376.PlanID = 79376                               
      
  Left Join DataIOMemberCoverage MC79378                                
   On MC79378.MemberID = ESO.MemberID                                
   And MC79378.mapJobID = ESO.mapJobID                                 
   And MC79378.mapErrorCode is Null                                
   And IsNull (MC79378.CoverageEndDate, @NullDate) >= @dateDaysToSend    
   And IsNull (MC79378.CoverageEndDate,'01/01/9999') >= IsNull(MC79378.CoverageBeginDate,'01/01/9999') -- As per ISD v.2014.07  
   And MC79378.PlanID = 79378  
                                   
  Left Outer Join #SalHist SH                                  
   On SH.MemberID = ESO.MemberID                                  
 Where ESO.mapJobID =@intJobID              
        
  ------------------------------------------      
  -- Removed: ISD v.2014.06 <QC:189658>            
  --And  IsNull (ME.TerminationDate, '01/01/9999') >= @dateDaysToSend                                  
  ------------------------------------------      
        
  And (   MC79916.PlanID = 79916                                  
    or MC79380.PlanID = 79380                                  
    or MC79381.PlanID = 79381                                  
    or MC79382.PlanID = 79382                                  
    or MC79375.PlanID = 79375                                  
    or MC79376.PlanID = 79376                                  
    or MC79378.PlanID = 79378                                  
    or MC79917.PlanID = 79917)          
  And  ((ME.TerminationDate Is Null and @intFullFile = 1) or @intFullFile = 0)                                  
                                  
  --------------------------------------------------------------------------------------                            
  SET @varLogMsg = 'Completed: Update DataIOESO (Primary update), Rowcount: ' + Cast(@@ROWCOUNT As VarChar)                                                                                                                                       
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                               
  --------------------------------------------------------------------------------------                     
                              
 --Do not send Employee Benefits for Death Events                                  
 Update DataIOESO                                  
  Set EmployeeBasicLIFECoverage = Null,                                  
   EmployeeVolLIFECurrentElection = Null,                                  
   EmployeeBasicADDCoverage = Null,                                  
   EmployeeVolADDCurrentElection = Null                                  
 From DataIOESO ESO                                  
 Where ESO.mapJobID =@intJobID                                  
  And ESO.Event In ('D','V')                                  
                                  
 Update DataIOESO                                  
  Set Event = Null                               
 From DataIOESO ESO                                  
 Where ESO.mapJobID =@intJobID                                  
  And ESO.Event In ('D','V')                                  
  And SpouseVolLIFECurrentElection Is Null                                  
  And SpouseVolADDCurrentElection Is Null                                  
  And ChildVolLIFECurrentElection Is Null                                  
  And ChildVolADDCurrentElection Is Null                                  
                            
  --------------------------------------------------------------------------------------                            
  SET @varLogMsg = 'Completed: Update DataIOESO Do not send Employee Benefits for Death Events, Rowcount: ' + Cast(@@ROWCOUNT As VarChar)          
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                               
  --------------------------------------------------------------------------------------                            
                                 
  -- Remove Termed Employees From Base File                                  
If @intFullFile = 1                                  
   Update DataIOESO                                  
   Set Event = Null                                  
   From DataIOESO ESO                                  
   Where ESO.mapJobID =@intJobID                                  
   And TerminationDate Is Not Null                                  
                      
  --------------------------------------------------------------------------------------                            
  SET @varLogMsg = 'Completed: Remove Termed Employees From Base File, Rowcount: ' + Cast(@@ROWCOUNT As VarChar)                                                                                                                                        
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                               
  --------------------------------------------------------------------------------------                     
                              
  -------------------                               
  Drop Table #SalHist                               
  -------------------                            
                              
  --------------------------------------------------------------------------------------                            
  SET @varLogMsg = 'End: sp_CustomJobLogic_UnitedRefrigeration_S10 ' + Cast(Convert(VarChar(25),GetDate(),120) As VarChar)                          
  EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                          
  --------------------------------------------------------------------------------------                               
 End Try                                  
                                  
 Begin Catch                                  
	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID)                                   
                                  
  -- Store the Error Message in the var                                  
  Select @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() As VarChar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() As VarChar)                                  
                                  
  --This will Raise the Error with the SP Name :: Error Message Set Above                                  
  Set @varMessage = @varSPName + ' :: ' + ISNull(@varMessage,'')                      
                                  
  /*************************************************************************                                  
  Log Error And Conclude Job Logging to mapDataProcessorMonitor                                  
  *************************************************************************/                                  
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0                                  
                                  
  RaisError(@varMessage, 16, 1)                                  
 End Catch                                  
                            
End 