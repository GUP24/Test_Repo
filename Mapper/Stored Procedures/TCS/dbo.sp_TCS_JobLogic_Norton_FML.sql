Create Procedure stage.sp_TCS_JobLogic_Norton_FML                                                                                                                  
      (                                                                                                                  
       @intClientID  as int,                                                                                                                  
       @intJobID  as int,                                                                                                                  
       @intSystemID  as int,                                                                                                                  
       @intJobRunLogID  as int,                                                                                                                  
       @intTestMode  as int,                                                                                                                  
       @intAuditMode  as int,                                                                                                                  
       @intTrackChanges as int                                                                                                                 
      )                                                                                                                  
                                                                                                                  
                                                                                                                  
As                                                                                                                  
Begin                                                                                                                  
                                                                                                                  
/******************************************************************                                                                                                                  
Purpose : This Proc will run FML job-specific logic for Norton HealthCare                                                                                                                 
                                                                                                                  
Inputs : ClientID                                                                                                                  
  JobID                                                                                                                  
  TestMode                                                                                                                  
  AuditMode                                                                                                                  
  TrackChanges                                                                                                                  
                                                                                                                    
Returns : None                                                                                                                  
                                                                                                                  
Authors : Ray Shannon  05-May-2016                                                                                                                  
                                                                                                                  
History :                                                                                                                   
    
Notes : New Feed QC #207414                                           
*******************************************************************/                                                           
                              
Declare @intError    int                                                                                       
Declare @varMessage    varchar(255)                                                                                
Declare @varSPName    varchar(50)                                                               
                                                                              
Declare @varStoredProc   varchar(200)                                                     
Declare @varLogMsg    varchar(500)                                                                                             
Declare @vcRegValue    varchar(255)                                                    
Declare @dteRunDate    DateTime                                                                               
Declare @dteReportingPeriodStart  DateTime                                                                                                                 
Declare @dteReportingPeriodEnd   DateTime                                                        
Declare @key     varchar(30)                                                        
                                                                            
                                                    
DECLARE @intCountOfDetailRecords   int                                                               
                                                                                                                  
/*                                                                                               
 Declare @intClientID  int                                                                                   
 Declare @intJobID   int                                                                   
 Declare @intJobRunLogID  int                                                                                                                  
 Declare @intTestMode  int                                                                                                                  
 Declare @intAuditMode  int                                                                                                               
 Declare @intTrackChanges int                                                                                      
                                                                                                                  
 Set  @intClientID  = 22056                                                                                                         
 SET @intJobID  = 3336                                                                                                                  
 SET @intJobRunLogID  = -1                                                                                                                  
 SET @intTestMode   = 1                                                                                          
 SET @intAuditMode  = 0                                                                                                                  
 SET @intTrackChanges = 0                                                                                                            
*/                                                                                                                  
Begin Try                                                                                                                 
                                                                                                           
Set @varStoredProc = 'sp_TCS_JobLogic_Norton_FML'                                            
                  
/******************************************************************                               
  Set Run Date                                                  
*******************************************************************/                                                                                      
Set @varLogMsg = 'Set Run Date'                                                                                                                   
                                
Exec sp_mapGetDBRegValue @intClientID,                                                     
      @intJobID,                                                                                                                 
      'JobRunDate',                                                                                           
      @vcRegValue OUTPUT                                                                                                                  
                                                            
If (@vcRegValue Is Null or IsDate(@vcRegValue) = 0)                                                                                                   
Begin                                                                        
 Set @dteRunDate = GetDate()                                                                                                                  
End                                                                                                                  
Else                                                                                                        
Begin                                                
 Set @dteRunDate = Convert (DateTime, @vcRegValue)                                                                                                                  
End                                                                                               
                                                                
SET @vcRegValue = NULL                                                                                                                  
                                                                                                     
/*                                                                                                                  
   Set Reporting Period Start/End                                                                                            
   to be 30 days in the past from run date                                                                                                                  
*/                                                                                                    
--SET @dteReportingPeriodEnd =DATEADD(DAY,-1,@dteRunDate)                                                                                                                        
--SET @dteReportingPeriodStart =DATEADD(DAY,-30,@dteReportingPeriodEnd)                                                                                                                
                            
                                                   
SET @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar(8), @dteRunDate, 112)                                                                                                                                         
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                                                                              
                                                                                                               
                                                                                                                
/******************************************************************                                         
 Detail Record Mapping - Build Approved Leave List                                       
*******************************************************************/               
Set @varLogMsg = 'Detail Record Mapping - Build Approved Leave List'                                                                                                                  
                                                                                                      
Select Distinct                               
 LPPS.EventID,                                                                                                                
 LPPS.PeriodID,                                                  
 Min(L.PeriodTypeCode) as PeriodTypeCode,                                                                                                                  
SubString (Max (Right ('0000' + Cast (LPPS.PeriodID As VarChar(3)),4) + Case LPPS.ProtectionStatusDescription                                                                                     
  When 'Approved' Then '6'+LPPS.ProtectionStatusDescription                                                                                                                  
  When 'APPROVED-NON COUNT' Then '5Approved'                                                                                  
 When 'Pending' Then '4'+LPPS.ProtectionStatusDescription                                                                    
  When 'Cancelled' Then '3'+LPPS.ProtectionStatusDescription                                                                              
  When 'Denied' Then '2'+LPPS.ProtectionStatusDescription                                                                                                                  
  When 'Cancelled-Error' Then '1Cancelled'                                                                                                                  
  Else '4Pending'                                                                                                          
 End),6,25) As LeaveStatus,                                                                                                                
 L.BeginDate,                                                  
 L.EndDate,                                                                                                                 
 0 As CurrentLeave,                                                                    
 0 As EarliestLeave,                                                                                  
 0 As EarliestReduced                                                                                                                 
Into #TmpLeaveStatus                                                                                                                 
From DataIOFMLLeaveProtectionStatus LPPS                                                                    
 Inner Join DataIOFMLLeave L                                                                                                                  
  On L.mapJobId = LPPS.mapJobId                                                                             
  And L.EventID  = LPPS.EventID                                                                                                                
  And L.PeriodID = LPPS.PeriodID                                                                                                                  
  And L.mapErrorCode Is Null                                                                                                                                                                                                    
Where LPPS.mapJobID = @intJobID                                         
 And ( LPPS.ProtectionStatusDescription Like '%Approved%')                 
 --And L.PeriodTypeCode in ('Full','RED')                                                                                    
Group By                   
LPPS.EventID,  
 LPPS.PeriodID,                                                                  
 L.BeginDate,                                                      
 L.EndDate                                                                                                                
                                                                                              
                                                                             
Update #TmpLeaveStatus                                                                      
Set CurrentLeave = 1                                                                            
From #TmpLeaveStatus T                                                                         
Where T.EndDate = (Select max (T2.EndDate) From #TmpLeaveStatus T2 Where T2.EventID = T.EventID)                                                                                                                 
                                                                                                                
Update #TmpLeaveStatus                        Set EarliestLeave = 1                                                                                                                  
From #TmpLeaveStatus T                                                 
Where T.EndDate = (Select min (T2.EndDate) From #TmpLeaveStatus T2 Where T2.EventID = T.EventID)                                                                                  
                                                                    
Update #TmpLeaveStatus                                                                                              
Set EarliestReduced = 1                                                            
From #TmpLeaveStatus T                                                                                
Where T.PeriodID = (Select min (T2.PeriodId) From #TmpLeaveStatus T2 Where T2.EventID = T.EventID AND T2.PeriodTypeCode = 'RED')                                                                           
                                                  
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                                                                                                  
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                                                       
                                                                                                                 
                                                                                                                
                                                                                                          
/******************************************************************                                                                                                     
 Detail Record Mapping - Build Full Leave List                                                                                                                  
*******************************************************************/                                                                                                                  
Set @varLogMsg = 'Detail Record Mapping - Build Full Leave List'                                                                 
                                                                           
Select Distinct                                        
 LPPS.EventID,                                                                                                     
 LPPS.PeriodID,                                             
 Min(L.PeriodTypeCode) as PeriodTypeCode,              
 SubString (Max (Right ('0000' + Cast (LPPS.PeriodID As VarChar(3)),4) + Case LPPS.ProtectionStatusDescription      
  When 'Approved' Then '6'+LPPS.ProtectionStatusDescription                          
  When 'APPROVED-NON COUNT' Then '5Approved'                                                                                                               
  When 'Pending' Then '4'+LPPS.ProtectionStatusDescription                                                                                                                
  When 'Cancelled' Then '3'+LPPS.ProtectionStatusDescription                                                         
  When 'Denied' Then '2'+LPPS.ProtectionStatusDescription                                                                                          
  When 'Cancelled-Error' Then '1Cancelled'                                                                                                                                             
 End),6,25) As LeaveStatus,                                                                                                                
 L.BeginDate,                                                                                                                
 L.EndDate,                                                                                                                 
 0 As CurrentLeave,                                                                                                                
 0 As EarliestLeave                                                                                                                
Into #TmpFullLeave                                                                                                                
                            
From DataIOFMLLeaveProtectionStatus LPPS                                                                          
 Inner Join DataIOFMLLeave L                                                                                                                  
  On L.mapJobId = LPPS.mapJobId                                                                                                     
  And L.EventID  = LPPS.EventID                                                                                                                  
  And L.PeriodID = LPPS.PeriodID                                              
  And L.mapErrorCode Is Null                                                                                                      
                                             
Where LPPS.mapJobID = @intJobID                                                                                                            
 --And L.PeriodTypeCode in ('Full','RED')                                                                                                                
                            
Group By                                                                                                                  
 LPPS.EventID,                                                                   
 LPPS.PeriodID,                                                                                                                  
 L.BeginDate,                                                                                                                
 L.EndDate                                                                                
                            
                                                                   
                                                                     
Update #TmpFullLeave                                                                                                              
Set CurrentLeave = 1                                                                                                       
From #TmpFullLeave T  
Where T.EndDate = (Select max (T2.EndDate) From #TmpFullLeave T2 Where T2.EventID = T.EventID)                                   
                                                                                                           
Update #TmpFullLeave                                                                                                                  
Set EarliestLeave = 1                                                                                                                  
From #TmpFullLeave T                                                                                                                  
Where T.EndDate = (Select min (T2.EndDate) From #TmpFullLeave T2 Where T2.EventID = T.EventID)                                                                                           
                                                                                                                  
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                                                                           
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                                                 
                                                                                                                     
                                                                                             
                                                                               
/******************************************************************                                                                                                                  
 Detail Record Mapping - Build Classification Earliest Dates Leave List                                                                                                                  
*******************************************************************/                                                                        
Set @varLogMsg = 'Detail Record Mapping - Build Classification Earliest Dates Leave List'                                                                                                                  
                                           
Select Distinct                                                                                                         
 LPPS.EventID,                                                                                                                
 Min(L.BeginDate) as BeginDate,                                       
 L.ClassificationID                                                                                                                             
Into #TmpLeaveClassification                                                                                                                  
                            
From DataIOFMLLeaveProtectionStatus LPPS                                                       
 Inner Join DataIOFMLLeave L                                                                                                                  
  On L.mapJobId = LPPS.mapJobId                                                                                                                  
  And L.EventID  = LPPS.EventID                                                                  
  And L.PeriodID = LPPS.PeriodID                                                                                                                  
  And L.mapErrorCode Is Null                                
                            
Where LPPS.mapJobID = @intJobID                                    
 And ( LPPS.ProtectionStatusDescription Like '%Approved%')                                
 --And L.PeriodTypeCode in ('Full','RED')               
                            
Group By                                                                                                  
 LPPS.EventID,                       
 L.ClassificationID                                                                                               
                                                                                             
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                                                                                        
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                                                                                      
                                                                                                  
                                                                                                           
/*******************************************************************                                                    
Detail Record Mapping - Build a temp table of latest Pending records sent                                                                          
Added as rev 14 requirement.                                                                          
*******************************************************************/                                                                           
Set @varLogMsg = 'Detail Record Mapping - build Latest Pending Records Sent List'                                                                           
                                                                              
Select                                                             
   Field2,                                                                            
   Field5,                                                                            
   Row_Number() Over ( Partition By Field2 Order By mapDataChangeDate Desc) As Latest                                                                            
Into #TmpPENDates                                                                            
                            
From ArchiveDataIOGenericFMLAHistory AH                                                                            
                            
Where AH.mapJobId = @intJobID                                                                            
   And AH.KeyField3 = 'PEN'                                
   And AH.mapActionCode In ('N','C')                                                                            
   And AH.mapErrorCode Is Null                                                                          
                                                                             
                                                                             
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                                                             
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                                                          
                                                       
/*************************************************                                                    
Detail Record Mapping - Building STD Temp Tables                                               
*************************************************/                                             
                                
Set @varLogMsg = 'Detail Record Mapping - Building STD Temp Tables'                                  
     
Select                                             
 L.EventID,                                                     
 L.PeriodID,                                                     
 L.BeginDate,                                                    
 L.CurrentStatus,                                                    
 Null as LastDate                                    
into #TmpSTDFMLLastBeginDate                                                    
                            
From DataIOFMLLeave L                                                    
Inner Join DataIOFMLRefLeaveClassification CL                                                                                          
   On CL.mapJobId = L.mapJobId                                                                                                          
   And CL.ClassificationID = L.ClassificationID                                                    
                            
Where L.mapJobID = @intJobID                
AND CL.LongDescription like ('STD%')             
-- AND CL.LongDescription like ('STD/FML%')                                                    
and L.PeriodTypeCode = 'FULL'                                                    
AND L.CurrentStatus = 'Approved'                                                    
                                                    
                                                    
Update #TmpSTDFMLLastBeginDate                                                                
Set LastDate = 1                                                                
                            
From #TmpSTDFMLLastBeginDate T                                                      
                            
Where T.PeriodID = (Select max (T2.PeriodId) From #TmpSTDFMLLastBeginDate T2 Where T2.EventID = T.EventID)                                         
                                                    
                                                    
Select                                                     
 C.ClaimID,                             
 L.EventID,                                                     
 L.PeriodID,                                                     
 L.BeginDate,                                                    
 L.CurrentStatus,                                                    
 Null as FirstDate,                                    
 L.ClassificationID                                                    
Into #TmpSTDBeginDate                                          
                            
From DataIOFMLLeave L                                                    
Inner Join DataIOFMLEventSTDClaim C                                                     
 on L.mapJobID = C.mapJobID and                                       
 L.EventID = C.EventID                                                    
Inner Join DataIOClaimStatus CS                                                          
 On CS.ClaimId = C.ClaimId                                                          
 And CS.mapJobId = C.mapJobID                                                     
 And Convert(VarChar, CS.BeginRowDate,112)<= GETDATE()                                                          
   And Convert(VarChar, CS.EndRowDate,112)>= GETDATE()                                            
 inner Join DataIOFMLEvent E           
  On E.EventID =  L.EventID                                            
  And E.mapJobId = L.mapJobID                                             
  And E.OpenLeaveIndicatorCode = 'O'                                                         
                            
Where L.mapJobID = @intJobID      
and L.ClassificationID in (2,4098,2562,2050,514,4098)                           
and PeriodTypeCode = 'FULL'                                          
                               
                                                   
Update #TmpSTDBeginDate                                                                
Set FirstDate = 1                    
From #TmpSTDBeginDate T                                                                
Where T.BeginDate = (Select Min (T2.BeginDate) From #TmpSTDBeginDate T2                                                     
join #TmpSTDFMLLastBeginDate FML On FML.EventID = T2.EventID                                                     
and FML.LastDate = 1                                                    
Where T2.EventID = T.EventID                                            
and T2.BeginDate <= FML.BeginDate                                      
-- and T2.BeginDate >= FML.BeginDate                                          
)                                                          
                                                    
Update #TmpSTDBeginDate            
Set FirstDate = 1                                                                
From #TmpSTDBeginDate T                                      
Where T.BeginDate = (Select Min (T2.BeginDate) From #TmpSTDBeginDate T2                                                     
Where T2.EventID = T.EventID)                                                    
and T.EventID not in (Select EventID  from #TmpSTDBeginDate where FirstDate = 1)                                                    
                                  
Select                                                     
 C.ClaimID,                                                     
 L.EventID,                                                     
 L.PeriodID,                                                     
 L.BeginDate,                                                    
 L.CurrentStatus,                                                    
 Null as FirstDate,                                    
 L.ClassificationID                                                    
into #TmpSTDApproved                                                    
                            
From DataIOFMLLeave L                                                    
Inner Join DataIOFMLEventSTDClaim C                                                     
 on L.mapJobID = C.mapJobID and                                       
 L.EventID = C.EventID                                                    
Inner Join DataIOClaimStatus CS                                                          
 On CS.ClaimId = C.ClaimId                                                          
 And CS.mapJobId = C.mapJobID                                                     
 And Convert(VarChar, CS.BeginRowDate,112)<= GETDATE()                                                     
   And Convert(VarChar, CS.EndRowDate,112)>= GETDATE()                                      
 inner Join DataIOFMLEvent E                                            
  On E.EventID =  L.EventID                                            
  And E.mapJobId = L.mapJobID                                             
  And E.OpenLeaveIndicatorCode = 'O'                                                         
                            
Where L.mapJobID = @intJobID                                                     
and L.ClassificationID in (2,4098,2562,2050,514,4098)                                                  
and PeriodTypeCode = 'FULL'                                          
and L.CurrentStatus in ('Approved')                                  
                                  
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                                                             
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                  
                                                    
/**********************************************                                
 Detailed Record Mapping - Build Pending List                                
 Only utilized in the #22 RFL/RFL       
                                 
 ***********************************************/                                                     
 Set @varLogMsg = ' Detailed Record Mapping - Build Pending List'                                    
                                             
Select Distinct                                                                            
 LPPS.EventID,                                                                                                
 LPPS.PeriodID,                                                                                                
 Min(L.PeriodTypeCode) as PeriodTypeCode,                                
 SubString (Max (Right ('0000' + Cast (LPPS.PeriodID As VarChar(3)),4) + Case LPPS.ProtectionStatusDescription                                                                     
  When 'Approved' Then '6'+LPPS.ProtectionStatusDescription                                                                                                  
  When 'APPROVED-NON COUNT' Then '5Approved'                                                                                       
 When 'Pending' Then '4'+LPPS.ProtectionStatusDescription                                                                                                  
  When 'Cancelled' Then '3'+LPPS.ProtectionStatusDescription                                            
  When 'Denied' Then '2'+LPPS.ProtectionStatusDescription                                                                                                  
  When 'Cancelled-Error' Then '1Cancelled'                                 
  Else '4Pending'                                                                                          
 End),6,25) As LeaveStatus,                                                                                                
 L.BeginDate,                                                                                             
 L.EndDate,                                                                      
 0 As CurrentLeave,                                                                          
 0 As EarliestLeave,                                                                  
 0 As EarliestReduced                                                                                                 
Into #TmpLeavePENStatus                                                                                                  
From DataIOFMLLeaveProtectionStatus LPPS                                                                       
 Inner Join DataIOFMLLeave L                                                                                                  
  On L.mapJobId = LPPS.mapJobId                               
  And L.EventID  = LPPS.EventID                                                                     
  And L.PeriodID = LPPS.PeriodID                                                                                                  
  And L.mapErrorCode Is Null                                                                                                            
Where LPPS.mapJobID = @intJobID                                                                                                  
 And ( LPPS.ProtectionStatusDescription Like '%Pending%')                                                                                                  
 And L.PeriodTypeCode in ('Full','RED')                               
Group By                                                                          
 LPPS.EventID,                                                      
 LPPS.PeriodID,                    
 L.BeginDate,                
 L.EndDate                                  
                                 
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                                       
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg      
                                 
                                                                                                                               
/******************************************************************                                                                    
1. 'LEAVE - PROTECTED' - Earliest Effective date.                                                            
*******************************************************************/                 
                                                                                                         
Set @varLogMsg = 'LEAVE - PROTECTED'                                                                                                                                                
                                                                                                            
 INSERT INTO DataIOGenericFMLA (         
  mapDataChangeDate          
 ,mapJobID          
 ,mapJobRunLogID          
 ,mapDirectionFlag          
 ,mapSystemID          
 ,mapClientID          
 ,mapRecordType          
 ,KeyField1          
 ,KeyField2          
 ,KeyField3          
 ,Field1          
 ,Field2          
 ,Field3          
 ,Field4          
 ,Field5          
 ,Field50          
 ,Field51 )           
 SELECT DISTINCT            
  @dteRunDate         
 ,@intJobID          
 ,@intJobRunLogID          
 ,0          
 ,@intSystemID          
 ,@intClientID          
 ,'D'          
 ,Lv.EventID          
 ,cast(Lv.EventID as varchar)  + cast(LV.PeriodID as varchar)           
 ,LPT.ShortDescription          
 ,SubString(Ind.EmployeeTaxpayerID,6,4)          
 ,RTRIM(Ind.EmployeeID)          
 ,'LEAVE'             
 ,CONVERT(varchar, cast(Lv.BeginDate as datetime),112)          
 ,'PROTECTED'          
 ,Lv.EventID          
 ,Lv.PeriodID         
 FROM DataIOFMLEvent Ev          
 INNER JOIN DataIOFMLEmployee Emp          
  On Emp.mapJobID   = Ev.mapJobID          
  And Emp.PartyID   = Ev.EmployeePartyID          
 INNER JOIN DataIOFMLLeave Lv          
  ON  Lv.mapJobID  = Ev.mapJobID          
  And  Lv.EventID   = Ev.EventID          
 INNER JOIN DataIOTCSDemo Ind          
  ON  Ind.mapJobID   = Ev.mapJobID          
  AND  Ind.EmployeeTaxpayerID   = Emp.TaxPayerID          
 INNER JOIN DataIOFMLLeaveProtectionStatus Lps          
    ON Lps.mapjobid = Ev.mapJobID           
   AND Lps.EventID   = Lv.EventID          
   AND  Lps.PeriodID   = Lv.PeriodID LEFT JOIN DataIOFMLRefReasonForLeave Rfl                                                                                                            
  ON  Rfl.ID    = Ev.ReasonForLeaveID                                                                      
  AND  Rfl.mapJobID  = @intJobID Left Outer Join DataIOFMLRefLeaveProtectionType LPT                                                                                                            
 On LPT.mapJobID = Lps.mapJobId                                                                                                            
 And LPT.ProtectionTypeID = Lps.ProtectionTypeID  WHERE  Ev.mapJobID = @intJobID          
AND  Lps.ProtectionStatusDescription like 'Approved%'          
AND  Lv.PeriodID = (          
  SELECT MIN(PeriodID)          
  FROM DataIOFMLLeave          
  WHERE  EventID  = Ev.EventID          
  AND  mapJobID = Ev.mapJobID          
  AND  PeriodTypeCode = 'FULL'          
  AND     CurrentStatus = 'Approved'          
 --  AND cast(BeginDate as datetime) <= '07/01/2016'          
  )          
 AND cast(Lv.BeginDate as datetime) <= @dteRunDate          
 and LPT.ShortDescription in ('FMLA','Norton Parental Leav')                    
                       
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                                         
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                                                            
      
          
          
/******************************************************************                                                
2. 'LEAVE - NOT PROTECTED' - Earliest Effective date.                                                            
*******************************************************************/                                                                                                              
                                                                                                         
Set @varLogMsg = 'LEAVE - NOT PROTECTED'                                                                                                                                                
                                                                                               
  INSERT INTO DataIOGenericFMLA (           
  mapDataChangeDate          
  ,mapJobID          
  ,mapJobRunLogID          
  ,mapDirectionFlag          
  ,mapSystemID          
  ,mapClientID          
  ,mapRecordType          
  ,KeyField1          
  ,KeyField2          
  ,KeyField3          
  ,Field1          
  ,Field2          
  ,Field3          
  ,Field4          
  ,Field5          
  ,Field50          
  ,Field51 )          
          
  SELECT DISTINCT            
   @dteRunDate         
  ,@intJobID          
  ,@intJobRunLogID          
  ,0          
  ,@intSystemID          
  ,@intClientID          
  ,'D'          
  ,Lv.EventID          
  ,cast(Lv.EventID as varchar)  + cast(LV.PeriodID as varchar)       
  ,LPT.ShortDescription          
  ,SubString(Ind.EmployeeTaxpayerID,6,4)        
  ,RTRIM(Ind.EmployeeID) AS FIELD2          
  ,'LEAVE'          
  ,CONVERT(varchar, cast(Lv.BeginDate as datetime),112)         
  ,'NOTPROTECTED'          
  ,Lv.EventID          
  ,Lv.PeriodID         
  FROM DataIOFMLEvent Ev          
 INNER JOIN DataIOFMLEmployee Emp          
  On Emp.mapJobID   = Ev.mapJobID          
  And Emp.PartyID   = Ev.EmployeePartyID          
 INNER JOIN DataIOFMLLeave Lv          
  ON Lv.mapJobID  = Ev.mapJobID          
  And  Lv.EventID   = Ev.EventID          
 INNER JOIN DataIOTCSDemo Ind          
  ON  Ind.mapJobID   = Ev.mapJobID          
  AND  Ind.EmployeeTaxpayerID   = Emp.TaxPayerID          
 INNER JOIN DataIOFMLLeaveProtectionStatus Lps          
  ON Lps.mapjobid = Ev.mapJobID           
  AND Lps.EventID   = Lv.EventID          
  AND  Lps.PeriodID   = Lv.PeriodID         
 LEFT JOIN DataIOFMLRefReasonForLeave Rfl                                                                                                            
  ON  Rfl.ID    = Ev.ReasonForLeaveID                                                                      
  AND  Rfl.mapJobID  = @intJobID         
 Left Outer Join DataIOFMLRefLeaveProtectionType LPT                                                                                                            
  On LPT.mapJobID = Lps.mapJobId                                                                                                            
  And LPT.ProtectionTypeID = Lps.ProtectionTypeID          
 WHERE  Ev.mapJobID = @intJobID          
  AND  Lps.ProtectionStatusDescription like 'Approved%'          
  AND  Lv.PeriodID = (         
       SELECT MIN(PeriodID)         
       FROM DataIOFMLLeave 
       WHERE  EventID  = Ev.EventID          
       AND  mapJobID = Ev.mapJobID          
       AND  PeriodTypeCode = 'FULL'          
       AND     CurrentStatus = 'Approved'          
       --AND cast(BeginDate as datetime) <= '07/01/2016'          
       )          
  AND cast(Lv.BeginDate as datetime) <= @dteRunDate          
  AND LPT.ShortDescription not in ('FMLA','%STD%','Norton Parental Leav')                    
                                                                      
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                                         
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                                                            
            
            
            
/******************************************************************                                                                    
3. 'STD - NOT PROTECTED' - Earliest Effective date.                                                            
*******************************************************************/                                                                                                              
                                                                                                         
Set @varLogMsg = 'STD - LEAVE NOT PROTECTED'                                                                                                                                                
                                                                                                            
  INSERT INTO DataIOGenericFMLA (           
    mapDataChangeDate        
   ,mapJobID          
   ,mapJobRunLogID          
   ,mapDirectionFlag          
,mapSystemID          
   ,mapClientID          
   ,mapRecordType          
   ,KeyField1          
   ,KeyField2          
   ,KeyField3          
   ,Field1          
   ,Field2          
   ,Field3          
   ,Field4          
   ,Field5          
   ,Field50          
   ,Field51         
   )          
           
  SELECT DISTINCT            
   @dteRunDate         
  ,@intJobID          
  ,@intJobRunLogID          
  ,0          
  ,@intSystemID          
  ,@intClientID          
  ,'D'          
  ,Lv.EventID          
  ,cast(Lv.EventID as varchar)  + cast(LV.PeriodID as varchar)         
  ,CL.LongDescription          
  ,SubString(Ind.EmployeeTaxpayerID,6,4) as FIELD1          
  ,RTRIM(Ind.EmployeeID) AS FIELD2          
  ,'STD'           
  ,CONVERT(varchar, cast(Lv.BeginDate as datetime),112) AS FIELD4          
  ,'NOTPROTECTED'         
  ,Lv.EventID          
  ,Lv.PeriodID         
           
 FROM DataIOFMLEvent Ev          
 INNER JOIN DataIOFMLEmployee Emp          
  On Emp.mapJobID   = Ev.mapJobID          
  And Emp.PartyID   = Ev.EmployeePartyID          
 INNER JOIN DataIOFMLLeave Lv          
  ON  Lv.mapJobID  = Ev.mapJobID          
  And  Lv.EventID   = Ev.EventID          
 INNER JOIN DataIOTCSDemo Ind          
  ON  Ind.mapJobID   = Ev.mapJobID          
  AND  Ind.EmployeeTaxpayerID   = Emp.TaxPayerID          
 INNER JOIN DataIOFMLLeaveProtectionStatus Lps          
  ON Lps.mapjobid = Ev.mapJobID           
  AND Lps.EventID   = Lv.EventID      
  AND  Lps.PeriodID   = Lv.PeriodID        
 INNER JOIN DataIOFMLRefLeaveClassification CL                                                                                                        
  On CL.mapJobId = Ev.mapJobId                                                                                                        
  And CL.ClassificationID = Lv.ClassificationID         
  WHERE  Ev.mapJobID = @intJobID          
  AND  Lps.ProtectionStatusDescription like 'Approved%'          
  AND  Lv.PeriodID = (          
       SELECT MIN(PeriodID)          
       FROM DataIOFMLLeave   
       WHERE  EventID  = Ev.EventID          
       AND  mapJobID = Ev.mapJobID          
       AND  PeriodTypeCode = 'FULL'          
       AND     CurrentStatus = 'Approved'        
      --  AND cast(BeginDate as datetime) <= '07/01/2016'          
       )        
  AND CL.LongDescription in ('STD')      
  AND EV.OpenLeaveIndicatorCode not in ('C')        
        
                                                                      
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                           
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                                                            
    
    
/******************************************************************                                                                    
4. 'Term Pending - TERMPENDING' - Earliest Effective date.                                                            
*******************************************************************/                                                                                                              
                                                                                                         
Set @varLogMsg = 'TERMPENDING - TERMPENDING'                                                                                                                                                
                                                                                                            
  INSERT INTO DataIOGenericFMLA (           
    mapDataChangeDate        
   ,mapJobID          
   ,mapJobRunLogID          
   ,mapDirectionFlag          
   ,mapSystemID          
   ,mapClientID          
   ,mapRecordType          
   ,KeyField1          
   ,KeyField2          
   ,KeyField3          
   ,Field1          
   ,Field2          
   ,Field3          
   ,Field4          
   ,Field5          
   ,Field50          
   ,Field51         
   )          
           
  SELECT DISTINCT            
   @dteRunDate         
  ,@intJobID          
  ,@intJobRunLogID          
  ,0          
  ,@intSystemID          
  ,@intClientID          
  ,'D'          
  ,Lv.EventID          
  ,cast(Lv.EventID as varchar)  + cast(LV.PeriodID as varchar)         
  ,CL.LongDescription          
  ,SubString(Ind.EmployeeTaxpayerID,6,4) as FIELD1          
  ,RTRIM(Ind.EmployeeID) AS FIELD2          
  ,'TERMPENDING'           
  ,CONVERT(varchar, cast(Lv.BeginDate as datetime),112) AS FIELD4          
  ,'TERMPENDING'         
  ,Lv.EventID          
  ,Lv.PeriodID         
           
 FROM DataIOFMLEvent Ev          
 INNER JOIN DataIOFMLEmployee Emp          
  On Emp.mapJobID   = Ev.mapJobID          
  And Emp.PartyID   = Ev.EmployeePartyID          
 INNER JOIN DataIOFMLLeave Lv          
  ON  Lv.mapJobID  = Ev.mapJobID          
  And  Lv.EventID   = Ev.EventID          
 INNER JOIN DataIOTCSDemo Ind          
  ON  Ind.mapJobID   = Ev.mapJobID          
  AND  Ind.EmployeeTaxpayerID   = Emp.TaxPayerID          
 INNER JOIN DataIOFMLLeaveProtectionStatus Lps          
  ON Lps.mapjobid = Ev.mapJobID           
  AND Lps.EventID   = Lv.EventID          
  AND  Lps.PeriodID   = Lv.PeriodID        
 INNER JOIN DataIOFMLRefLeaveClassification CL                                                                                                        
  On CL.mapJobId = Ev.mapJobId                                                                                                        
  And CL.ClassificationID = Lv.ClassificationID         
  WHERE  Ev.mapJobID = @intJobID          
  AND  Lps.ProtectionStatusDescription like 'Approved%'          
  AND  Lv.PeriodID = (          
       SELECT MIN(PeriodID)          
       FROM DataIOFMLLeave          
       WHERE  EventID  = Ev.EventID          
       AND  mapJobID = Ev.mapJobID          
       AND  PeriodTypeCode = 'FULL'          
       AND     CurrentStatus = 'Approved'          
      --  AND cast(BeginDate as datetime) <= '07/01/2016'          
       )        
  AND CL.LongDescription in ('STD')      
  AND EV.OpenLeaveIndicatorCode in ('C')        
                    
                                                                      
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg       
    
  
/*****************************************************************  
***** Error out Exec employees that    
***** come across on the TCS file  
*****************************************************************/  
Set @varLogMsg = 'Error out Exec employees that on the TCS file'      
  
UPDATE DataIOGenericFMLA  
  
SET mapErrorCode = '89'  
FROM DataIOGenericFMLA DIO  
INNER JOIN tcsIndividualInfo TCS  
ON DIO.mapJobID = TCS.mapJobID  
AND DIO.mapClientID = TCS.mapClientID  
AND DIO.Field2 = SUBSTRING(TCS.EmployeeID, PATINDEX('%[^0 ]%', TCS.EmployeeID + ' '), LEN(TCS.EmployeeID))   
WHERE DIO.mapJOBID = @intJobID  
AND TCS.KeyEmployeeCode = 'Y'  
  
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                                         
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg    
      
/******************************************************************                                                                
  FML Details Record Mapping  LOA FCF  #3                                                
                                                                       
Notes: If an approved leave has a Leave Reason that is not EE Health, Newborn Paternity, Newborn Mother,                                                                       
Pregnancy Related, Adoption or Military and has a classification of FMLA and any other leave classification                                                                       
except Paid, send an Action of LOA and a reason of FCF with the effective date being the begin date of the earliest                                                                  
approved full leave period with that coding                    
*******************************************************************/                                                                                 
 /*                                                                                                        
Set @varLogMsg = 'LOA and FCF - FMLA except Paid'                                                         
                                     
                                 
INSERT INTO DataIOGenericFMLA (                                                  
 mapJobID,                                                                                 
 mapJobRunLogID,                                                                                                            
 mapDirectionFlag,                                                                                                            
 mapSystemID,                                                         
 mapClientID,                                                                                                            
 mapRecordType,                                                                                            
 mapActionCode,                    
 mapErrorCode,                                                       
 KeyField1,                          
 KeyField2,                                      
 KeyField3,                                 
 Field1,                                    -- Employee Number (TCS)  (Field1)                                                      
 Field2,                                           -- Leave Event Number   (Field2)     
 Field3,                                          -- Employee First Name   (Field3)                                                                                       
 Field4,   -- Employee Last Name   (Field4)                                          
 Field5,                                        -- Effective Date    (Field5)                                                                                                            
 Field6,                         -- File Action     (Field6)                                                                                   
 Field7,                                           -- File Action Reason   (Field7)                                                                                                            
 Field8,                                           -- Return to work date   (Field8)                                                                                      
 Field9,                                       -- Return to work status (Field9)                                                                                                                
 Field10,                                             -- End Date      (Field 10)                                                                                                         
 Field50                                           -- Period Type Code    (Field50)                                    
 )                                                                    
SELECT DISTINCT                                                                                                            
 @intJobID,                                                  -- mapJobID                                                                                                          
 @intJobRunLogID,                                       -- mapJobRunLogID                                                        
 0,                                              -- mapDirectionFlag                                 
 @intSystemID,                                                -- mapSystemID                                                                                        
 @intClientID,                                                -- mapClientID                                                                                                              
 'D',                                                     -- mapRecordType                                                                  
 NULL,                                         -- mapActionCode                                                     
 NULL,                                                     -- mapErrorCode                                                                                           
 CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar),                   -- KeyField1                                                                          
 'LOA',                                                    -- KeyField2                                                                                                              
 'FCF',                                     -- KeyField3                                                                                                          
 RTRIM(Emp.EmployeeID),                     -- Employee Number  (Field1)                  
 RIGHT('00000000' + RTRIM(Ev.EventID), 10),                -- EventID    (Field2)                                                     
 Emp.FirstName,                       -- First Name   (Filed3)                                      
 Emp.LastName,                       -- Last Name   (Filed4)                                                                                                          
 Convert(VARCHAR,CAST(ETLS.BeginDate AS DATETIME),112),             -- Effective Date  (Field5)                                                                                         
 'LOA',                         -- File Action   (Field6)                                                   
 'FCF',                         -- File Reason   (Field7)                                                                                                
 Case                                                                               
 When Ev.RTWDateTypeCode in ('C','V') Then CONVERT(VARCHAR(8),CAST(Ev.RTWDate AS DATETIME),112) END, -- Return To Work Date (Field8)                              
  Case                                                                                                         
 WHEN Ev.RTWDateTypeCode in ('C') THEN 'Confirmed'                                                                                                        
 WHEN Ev.RTWDateTypeCode in ('V') THEN 'Verified' END,             -- Return To Work Status (Field9)                                                                                                          
CONVERT(VARCHAR(8),CAST(ETLS.BeginDate AS DATETIME),112),            -- End Date (Field10)                                                                                    
Lv.PeriodTypeCode                      -- Period Type (Field50)                                                              
                                                                                                             
FROM DataIOFMLEvent Ev                                                               
 INNER JOIN DataIOFMLEmployee Emp                                                    
  On Emp.mapJobID   = Ev.mapJobID                                                                                                            
  And  Emp.PartyID   = Ev.EmployeePartyID                                           
 LEFT JOIN DataIOFMLRefReasonForLeave Rfl                                            
  ON  Rfl.ID    = Ev.ReasonForLeaveID         
  AND  Rfl.mapJobID  = @intJobID                                                         
 INNER JOIN #TmpLeaveStatus CTLS                                                                                                          
  on CTLS.EventID = Ev.EventID                                                                                      
  --AND CTLS.CurrentLeave = 1                                                                       
 INNER JOIN DataIOFMLLeave LV                                                                                                          
  ON LV.mapJobID = Emp.mapJobID                                                                                                  
  AND LV.EventID = Ev.EventID                                                                                                 
  AND LV.PeriodID = CTLS.PeriodID                                             
 INNER JOIN #TmpLeaveClassification ETLS                                                                                                          
  on ETLS.EventID = Ev.EventID                                                                                             
  And ETLS.ClassificationID = Lv.ClassificationID                                                                               
 Inner Join DataIOFMLLeaveProtectionStatus LPPS                                                                                                               
 On LV.mapJobId = LPPS.mapJobId                                                                                                          
 And LV.EventID  = LPPS.EventID                                             
 And LV.PeriodID = LPPS.PeriodID                                                             
 AND LPPS.ProtectionStatusDescription = 'Approved'                                                                                                           
 And LV.mapErrorCode Is Null                                            
Left Outer Join DataIOFMLRefLeaveProtectionType LPT                                                                                                            
 On LPT.mapJobID = LPPS.mapJobId                                                                                                            
 And LPT.ProtectionTypeID = LPPS.ProtectionTypeID                                                                          
Inner Join DataIOFMLRefLeaveClassification CL                                                                                    
                      
   On CL.mapJobId = Ev.mapJobId                                                                                                          
   And CL.ClassificationID = Lv.ClassificationID                                                                                                         
                                                                                                   
WHERE Emp.mapJobID = @intJobID                                                                                                            
 AND ISNULL(Emp.TaxPayerID,'') != ''                                                                                                          
 AND CTLS.LeaveStatus = 'Approved'                                                                                                            
 AND CTLS.PeriodTypeCode = 'FULL'                                                                                                          
 AND Rfl.ShortDescription not in ('EE Health', 'Pregnancy-Related', 'Adoption', 'Military', 'Newborn/Paternity', 'Newborn/Mother')                                                                                                                           









 AND CL.LongDescription like ('%FMLA%')                                                                      
 AND CL.LongDescription not like ('%Paid%')                                     
 AND Not Exists (Select * From DataIOGenericFMLA FD2                                                                                          
 Where FD2.mapJobID = Ev.mapJobID                                       
 AND FD2.KeyField1 = CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar)                                                                                          
 AND FD2.KeyField2 = 'LOA'                                 
 AND FD2.KeyField3 != 'PEN')                                                                           
                         
                                                                      
                                                                                         
                                                     
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                                                                                            
                                                                                                           
                                                                                                            
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                                          
                                                                                                                 
               
                                 
                                                          
/******************************************************************                                                                                                                
Notes: 10. If a full leave period is approved for STD only and any other protection or classification is denied, 
send an Action of STD and a Reason of STD with the effective      
date the begin date of the earliest approved full period with that coding.                                                         
                                                                                               
                                                       
*******************************************************************/                                                                                                              
                                                                                          
Set @varLogMsg = 'Classification of STD - STD/STD'                                                                                                               
                                          
                                                                                                            
INSERT INTO DataIOGenericFMLA (                                                                                                            
 mapJobID,                                                                                                            
 mapJobRunLogID,                                                                                                  
 mapDirectionFlag,                                                                                                          
 mapSystemID,                                       
 mapClientID,                                                                                                           
 mapRecordType,                                                                                                            
 mapActionCode,                                                                
 mapErrorCode,                                                                                                            
 KeyField1,                
 KeyField2,                                                           
 KeyField3,                                                                                        
 Field1,       -- Employee Number (TCS)  (Field1)                                                                          
 Field2,                         -- Leave Event Number   (Field2)                                                                                                            
 Field3,                         -- Employee First Name   (Field3)                                                                                                            
 Field4,                         -- Employee Last Name   (Field4)       
 Field5,                         -- Effective Date    (Field5)                                                                    
 Field6,                         -- File Action     (Field6)                                                                               
 Field7,                         -- File Action Reason   (Field7)                        
 Field8,                          -- Return to work date   (Field8)                        
 Field9                                                                                                  
 )                                  
SELECT DISTINCT                                                                                                            
 @intJobID,                                   -- mapJobID                                 
 @intJobRunLogID,                        -- mapJobRunLogID             
 0,                                      -- mapDirectionFlag                                                                                                              
 @intSystemID,                                 -- mapSystemID                                
 @intClientID,                             -- mapClientID                                                    
 'D',        -- mapRecordType                                      
 NULL,          -- mapActionCode                                                                            
 NULL,          -- mapErrorCode                                                                                                              
 CAST(SBD.EventID as Varchar),    -- KeyField1                                                                                                              
 'STD',          -- KeyField2                                                            
 'STD',     -- KeyField3                                                                                                  
 RTRIM(EMP.EmployeeID) AS Subscriber,      -- Employee Number  (Field1)                                                                                     
 RIGHT('00000000' + RTRIM(SBD.EventID), 10), -- EventID    (Field2)                                                                 
 ME.NameFirst,                              -- First Name   (Filed3)                                                                                       
 ME.NameLast,                               -- Last Name   (Filed4)                                                     
 Convert(VarChar(8),Cast(SBD.BeginDate AS DATETIME),112),               -- Effective Date  (Field5)                                                                                                          
 'STD',                                     -- File Action                                                                                                              
 'STD',                                      -- File Reason                        
 CASE                                
 When FML.RTWDateTypeCode in ('C','V') Then Convert(VarChar(8),Cast(FML.RTWDate AS DATETIME),112) END,                      
 CASE                                                                                                         
 WHEN FML.RTWDateTypeCode in ('C') THEN 'Confirmed'                                                                                                        
 WHEN FML.RTWDateTypeCode in ('V') THEN 'Verified' END                                                                                                                                     
From DataIOClaim C                                              
 Inner Join DataIOClaimantInfo CLI                                                
  On CLI.SubscriberID = C.SubscriberID               
   And CLI.ClaimID = C.ClaimID                                                
   And CLI.mapJobID = C.mapJobID                                                          
 Inner Join DataIOClaimStatus CS                                                          
  On CS.ClaimId = C.ClaimId                                                          
   And CS.mapJobId = C.mapJobID                                                            
   And Convert(VarChar, CS.BeginRowDate,112)<= GETDATE()                                                          
   And Convert(VarChar, CS.EndRowDate,112)>= GETDATE()                               
 Inner Join DataIOMember ME                             
  On C.SubscriberID = ME.SubscriberID                                                          
      And C.mapJobID = ME.mapJobID                                              
 Inner Join DataIOFMLEmployee Emp                                                
  On Emp.mapJobID = CLI.mapJobID                                                
   And EMP.TaxPayerID = Replace (Me.SSN,'-','')                                                    
 Inner Join DataIOFMLRefLeaveClassification CL                                                                                          
  On CL.mapJobId = C.mapJobID                                                                          
  --And CL.ClassificationID = Lv.ClassificationID                                                        
 Inner Join DataIOSTDClaimCoverage STD                                                          
  On C.ClaimID = STD.ClaimID                                                             
   And C.mapJobID = STD.mapJobID                                                     
 Inner Join #TmpSTDBeginDate SBD                                                    
  ON SBD.ClaimID = STD.ClaimID                                                       
   and SBD.FirstDate = 1                        
 Inner Join DataIOFMLEventSTDClaim FMST                        
 on FMST.ClaimID = C.ClaimID                        
 Inner join DataIOFMLEvent FML                        
 On FMST.EventID = FML.EventID                                                                                                    
WHERE C.mapJobID = @intJobID                                                        
 And C.AdminAreaCode In ('SIS','STD')                                                    
 AND (ClaimStatusEventCode = 'OP' or ClaimStatusTypeCode = 'PAYINP') --added PAYINP                                                                                                             
                                                  
                                                                                           
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                                                                                                                                                 
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                                                                          
                                   
                                                                      
/******************************************************************                                                                                               
                                                                      
11. If a full leave period is approved for both FMLA and STD, send an Action of STD and a reason of STF with the effective date the begin date of the earliest approved full               
leave period with that coding.                                                                    
                 
                                                                                                          
*******************************************************************/                                                      
                                                                                                         
Set @varLogMsg = 'Classification of STD only/STD and FMLA '                                                                                     
                                                                                                  
                                                                                                            
INSERT INTO DataIOGenericFMLA (                                                                                                 
 mapJobID,                                                                                                            
 mapJobRunLogID,                                                                    
 mapDirectionFlag,                                                  
 mapSystemID,                                                                          
 mapClientID,                                                                     
 mapRecordType,                                       
 mapActionCode,                                                   
 mapErrorCode,                                      
 KeyField1,                                                                
 KeyField2,                                                                                                            
 KeyField3,                                                                                                            
 Field1,                  -- Employee Number (TCS)  (Field1)                                                                                                            
 Field2,                         -- Leave Event Number   (Field2)                                                     
 Field3,                         -- Employee First Name   (Field3)                                                                                                            
 Field4,                         -- Employee Last Name   (Field4)                                                                                                            
 Field5,                        -- Effective Date    (Field5)                                 
 Field6,                         -- File Action     (Field6)                                                                                                            
 Field7,   -- File Action Reason   (Field7)                                                                                                            
 Field8,                         -- Return to work date   (Field8)                                               
 Field9,                             -- Return to work status  (Field9)                                                                                                                
 Field10,                            -- End Date      (Field 10)                                                                                                         
 Field50                -- Period Type Code    (Field50)                                                                                                
 )                                                                                                           
SELECT DISTINCT                                                                                                            
 @intJobID,                                   -- mapJobID                                                                     
 @intJobRunLogID,                                -- mapJobRunLogID                                                                                                              
 0,                                      -- mapDirectionFlag                                                                
 @intSystemID,                                -- mapSystemID                                                                                                              
 @intClientID,                                 -- mapClientID                                
 'D',                                     -- mapRecordType                                                                           
 NULL,                     -- mapActionCode                                                                                                              
 NULL,                                     -- mapErrorCode                                                     
 CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar),       -- KeyField1                                 
 'STD',                                         -- KeyField2                                                
 'STF',                           -- KeyField3                                                                                                          
 RTRIM(Emp.EmployeeID),                            -- Employee Number  (Field1)                                                                            
 RIGHT('00000000' + RTRIM(Ev.EventID), 10),             -- EventID    (Field2)                                       
 Emp.FirstName,                                 -- First Name   (Filed3)                                                                                       
 Emp.LastName,                                 -- Last Name   (Filed4)                                                                                                          
 Convert(VARCHAR,CAST(ETLS.BeginDate AS DATETIME),112),               -- Effective Date  (Field5)                                                                                                          
 'STD',                             -- File Action                                                             
 'STF',                        -- File Reason                                                                        
 Case                                                                         
 When Ev.RTWDateTypeCode in ('C','V') Then CONVERT(VARCHAR(8),CAST(Ev.RTWDate AS DATETIME),112) END,-- Return To Work Date (Field8)                                                                                                           
  Case                                                                                                        
 WHEN Ev.RTWDateTypeCode in ('C') THEN 'Confirmed'                                                                                        
 WHEN Ev.RTWDateTypeCode in ('V') THEN 'Verified' END,               -- Return To Work Status (Field9)                                                                                                          
 CONVERT(VARCHAR(8),CAST(ETLS.BeginDate AS DATETIME),112),               -- End Date (Field10)                
 Lv.PeriodTypeCode                               -- Period Type (Field50)                           
                                                                                             
                                                                                  
FROM DataIOFMLEvent Ev                                                                                         
 INNER JOIN DataIOFMLEmployee Emp                                                                                    
  On Emp.mapJobID   = Ev.mapJobID                                                                 
  And  Emp.PartyID = Ev.EmployeePartyID                                                                                                            
 LEFT JOIN DataIOFMLRefReasonForLeave Rfl                                                                                    
  ON  Rfl.ID    = Ev.ReasonForLeaveID                                                                                                             
  AND  Rfl.mapJobID  = @intJobID                                                                                       
 INNER JOIN #TmpLeaveStatus CTLS                                                                                                          
  on CTLS.EventID = Ev.EventID                                                                        
  --AND CTLS.CurrentLeave = 1                                                          
 INNER JOIN DataIOFMLLeave LV                                                                                                          
  ON LV.mapJobID = Emp.mapJobID                  
  AND LV.EventID = Ev.EventID                                                                                     
  AND LV.PeriodID = CTLS.PeriodID                                                                                                          
 INNER JOIN #TmpLeaveClassification ETLS                                         
  on ETLS.EventID = Ev.EventID                                                                               
  And ETLS.ClassificationID = Lv.ClassificationID                                                                       
 Inner Join DataIOFMLLeaveProtectionStatus LPPS                                                  
 On LV.mapJobId = LPPS.mapJobId                                                                                       
 And LV.EventID  = LPPS.EventID                                                     
 And LV.PeriodID = LPPS.PeriodID                                                                                                      
 AND LPPS.ProtectionStatusDescription like 'Approved%'                                                                                                             
 And LV.mapErrorCode Is Null                                                                                                            
Left Outer Join DataIOFMLRefLeaveProtectionType LPT                                                                                                          
 On LPT.mapJobID = LPPS.mapJobId                                                                                                            
 And LPT.ProtectionTypeID = LPPS.ProtectionTypeID                                                                                                 
Inner Join DataIOFMLRefLeaveClassification CL                                                                                          
   On CL.mapJobId = Ev.mapJobId                                                                                   
   And CL.ClassificationID = Lv.ClassificationID                                                                                                             
WHERE Emp.mapJobID = @intJobID                                                                                                            
 AND ISNULL(Emp.TaxPayerID,'') != ''                                      
 AND CTLS.LeaveStatus = 'Approved'                      
 AND CTLS.PeriodTypeCode = 'FULL'                                                                    
 AND CL.LongDescription like ('STD/FMLA%')                                                                     
                                         
                                                                                                           
                                                                                                            
                                             
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                                                                                            
                 
                                                        
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                            
                                                                                                                           
          
                        
                     
                    
*/                                                                                         
END Try                                             
/**********************************************************************************************                                                                      
**********************************************************************************************/                                                                                                                                                               





  
    
      
        
          
            
                                                                                                                
Begin Catch                                                              
                                                                                                                
  --Get the SP Name                                                 
SELECT @varSPName = OBJECT_NAME(@@PROCID)                                                                                                                 
                                                            
 -- Store the Error Message in the var                                                 
 Select @varMessage =                                                                                                                   
  Case @intError                                                            
   When 1 Then 'Error: There was a problem with ' + @varLogMsg + '.'                                                                                        
   Else 'General Error at ' + Cast(@intError as varchar)                           
  End                                                                                
                                                                                                                  
 --This will Raise the Error with the SP Name :: Error Message Set Above                                                                                                                  
 Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                                                                                                                  
                                                                                                                   
 /*************************************************************************                                                                                                                  
  Log Error and Conclude Job Logging to mapDataProcessorMonitor                                                                      
 *************************************************************************/                                                                                                                  
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0                                                 
                                                                                                
                                                                                          
 RaisError(@varMessage, 16, 1)                                                                                                                  
                                         
End Catch                                                                                                                 
End 

GO

Exec dba.stageToDbo

GO   

				   

		
	  
	  