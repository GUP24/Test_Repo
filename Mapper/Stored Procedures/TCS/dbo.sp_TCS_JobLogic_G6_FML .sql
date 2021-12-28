Create Procedure stage.sp_TCS_JobLogic_G6_FML                                                                      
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
Purpose : This Proc will run FML job-specific logic for G6                                                                     
                                                                      
Inputs : ClientID                                                                      
  JobID                                                                      
  TestMode                                                                      
  AuditMode                                                                      
  TrackChanges                                                                      
                                                                        
Returns : None                                                                      
                                                                      
Authors : Ray Shannon  18-May-2016                                                                      
                                                                      
History :                                                                       
                                                                      
Notes : New Feed QC #205772                                                                      
                                                                      
*******************************************************************/                                                                      
                                                                      
Declare @intError    int                                                                      
Declare @varMessage    varchar(255)                                                                      
Declare @varSPName    varchar(50)                                                                      
                                                                      
Declare @varStoredProc    varchar(200)                                                                      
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
                                                                      
 Set  @intClientID  = 20036                                               
 SET @intJobID  = 3407                                                                      
 SET @intJobRunLogID  = -1                                                                      
 SET @intTestMode   = 1                                
 SET @intAuditMode  = 0                                                                      
 SET @intTrackChanges = 0                                                  
*/                                                                      
Begin Try                                                                     
                                                               
Set @varStoredProc = 'sp_TCS_JobLogic_G6_FML'                                                                       
                                                             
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
SET @dteReportingPeriodEnd =DATEADD(DAY,-1,@dteRunDate)                                                                               
SET @dteReportingPeriodStart =DATEADD(DAY,-30,@dteReportingPeriodEnd)                                                                        
                                                                      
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
                                                                    
 And L.PeriodTypeCode in ('Full','RED')                                                                      
Group By                                                                   
 LPPS.EventID,                                                                      
 LPPS.PeriodID,                                                                  
 L.BeginDate,                               
 L.EndDate                                                                    
                                                                   
                                                                      
Update #TmpLeaveStatus                                            
Set CurrentLeave = 1                                                                      
From #TmpLeaveStatus T                                                                      
Where T.EndDate = (Select max (T2.EndDate) From #TmpLeaveStatus T2 Where T2.EventID = T.EventID)                                                                     
                                                                    
Update #TmpLeaveStatus                              
Set EarliestLeave = 1                                                                      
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
From DataIOFMLLeaveProtectionStatus LPPS                                                                 Inner Join DataIOFMLLeave L                                                                      
  On L.mapJobId = LPPS.mapJobId                                                                      
  And L.EventID  = LPPS.EventID                                                                      
  And L.PeriodID = LPPS.PeriodID                                                            
  And L.mapErrorCode Is Null                                                                    
                                                                   
Where LPPS.mapJobID = @intJobID                                                                
 And L.PeriodTypeCode in ('Full','RED')                                                                           
Group By                                                                      
 LPPS.EventID,                                                                      
 LPPS.PeriodID,                                                                      
 L.BeginDate,                                                         L.EndDate                                                                    
                                                                    
                                                                      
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
Set @varLogMsg = 'Detail Record Mapping - build Classification Earliest Dates Leave List'                                                                      
                                                                      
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
 And L.PeriodTypeCode in ('Full','RED')                                                         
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
                                
Select Distinct                             
   Field2,                              
   Field5,                              
   Row_Number() Over ( Partition By Field2 Order By mapDataChangeDate Desc) As Latest                 
  Into #TmpPENDates                              
  From ArchiveDataIOGenericFMLAHistory AH                              
  Where AH.mapJobId = @intJobID                              
   And AH.KeyField3 = 'LAP'                              
   And AH.mapActionCode In ('N','C')                              
   And AH.mapErrorCode Is Null                            
                               
                               
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                                                      
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                             
                            
/******************************************************************/                  
                  
                  
/******************************************************************                                                                          
Notes: If an approved leave period has a classification of FML and WC and does NOT have a                                                             
 Protection of CA CFRA and HAS a leave reason of EE Health, send an Action code of LOA and a reason code of WCF with the effective date                                                                   
 being the earliest approved full leave period with that coding.                             
                             
Updated: If an approved leave period has a classification of FML and WC and any protection and has a reason of EE Health send an                             
Action code of LOA and a reason code of WCF with the effective date being the earliest approved full leave period with that coding.                             
– added 9-6-16             
                                                                    
*******************************************************************/                                                                        
                                                                   
--Set @varLogMsg = 'Classification of FML AND WC AND NOT a Protection of CA CFRA AND HAS a leave reason of EE Health - LOA/FML'                     
Set @varLogMsg = 'Classification of FML AND WC AND HAS a leave reason of EE Health - LOA/FML'                                                                 
                                                            
                                                                      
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
 Field1,             -- Employee Number (TCS)  (Field1)                                                                      
 Field2,             -- Leave Event Number   (Field2)                                                                      
 Field3,             -- Employee First Name   (Field3)                                                                      
 Field4,             -- Employee Last Name   (Field4)                                                                      
 Field5,             -- Effective Date    (Field5)                                                                   
 Field6,             -- File Action     (Field6)                                                                      
 Field7,            -- File Action Reason   (Field7)                                                                      
 Field8,            -- Return to work date   (Field8)                                                
 Field9,                 -- Return to work status  (Field9)                                                                          
 Field10,                -- End Date      (Field 10)                                                     
 Field50             -- Period Type Code    (Field50)                                                                  
 )                                                                     
SELECT DISTINCT                                                                      
 @intJobID,                       -- mapJobID                                                                        
 @intJobRunLogID,                    -- mapJobRunLogID                                                                        
 0,                          -- mapDirectionFlag                                                              
 @intSystemID,                     -- mapSystemID                                                                        
 @intClientID,                    -- mapClientID                                  
 'D',                         -- mapRecordType                                                                        
 NULL,                         -- mapActionCode                                                                        
 NULL,                         -- mapErrorCode                                                                        
 CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar),    -- KeyField1                                                
 'LOA',                           -- KeyField2                                                                        
 'WCF',                           -- KeyField3                                                                    
 RTRIM(Emp.EmployeeID),                    -- Employee Number  (Field1)                                                                      
 RIGHT('00000000' + RTRIM(Ev.EventID), 10),            -- EventID    (Field2)                                                                      
 Emp.FirstName,                        -- First Name   (Filed3)                                                 
 Emp.LastName,                        -- Last Name   (Filed4)                                                                    
 Convert(VARCHAR,CAST(ETLS.BeginDate AS DATETIME),112),   -- Effective Date  (Field5)                                  
 'LOA',                           -- File Action   (Field6)                                                                    
 'WCF',                           -- File Reason   (Field7)                         
 Case                                        
 When Ev.RTWDateTypeCode in ('C','V') Then CONVERT(VARCHAR(8),CAST(Ev.RTWDate AS DATETIME),112) END,   -- Return To Work Date (Field8)                                                                     
  Case                                                                   
 WHEN Ev.RTWDateTypeCode in ('C') THEN 'Confirmed'                                                                  
 WHEN Ev.RTWDateTypeCode in ('V') THEN 'Verified' END,   -- Return To Work Status (Field9)                                                                    
 CONVERT(VARCHAR(8),CAST(ETLS.BeginDate AS DATETIME),112),  -- End Date (Field10)                                                                  
 Lv.PeriodTypeCode            -- Period Type (Field50)                                                                  
                                                                       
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
 AND Rfl.ShortDescription in ('EE Health')                                           
 --AND CL.LongDescription like ('FMLA')                                           
 --AND CL.LongDescription not like ('%State%')                                                                    
 --AND CL.LongDescription like ('WC/FMLA')                                                             
 And CL.LongDescription like ('%WC%FMLA%')                                                         
 --AND CL.LongDescription like ('%WC%')                                                          
 --AND LPT.ShortDescription not in ('CA CFRA')    ********************* removed as per v14 update - Rule 20                                                                    
 --AND LPT.ShortDescription not in ('CA CFRA','CA PREGNANCY-PDL' )                                                                
 --AND Rfl.ShortDescription not in ('NEWBORN/MOTHER')                                                    
                                                       
  AND Not Exists (Select * From DataIOGenericFMLA FD2                                                    
 Where FD2.mapJobID = Ev.mapJobID                        
 AND FD2.KeyField1 = CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar)                                                    
 AND FD2.KeyField2 = 'LOA'                                                    
 AND FD2.KeyField3 = 'LAP')                                                                     
                                     
                                                                      
                                                 
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                                                      
                                                             
                                                                      
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                                                      
                                                                  
                                                   
/******************************************************************                                                               
Notes: If an approved leave has a classification of State and a Protection of CA Pregnancy-PDL, with or without any other                                                                   
  concurrent classification AND then send an Action of LOA and a Reason of PDL with the effective date being the begin                                                                  
  date of the earliest approved full leave period with that coding.                                                                  
                
  If an approved leave period has a classification of State, with or without any other concurrent classification AND a Protection                                                                   
  of CA CFRA then send an Action of LOA and a Reason of CFR with the effective date being the begin date of the earliest approved                                                                   
  full leave period with that coding.                                                                  
                                                                    
*******************************************************************/                                                                        
           
Set @varLogMsg = 'Classification of State and a Protection of CA Pregnancy-PDL - LOA &/PDL/CFR/ASL'                                                                         
                                                       
                                                                      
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
 Field1,                     -- Employee Number (TCS)  (Field1)                                                                      
 Field2,                     -- Leave Event Number   (Field2)                                                                      
 Field3,                     -- Employee First Name   (Field3)                                                                      
 Field4,                       -- Employee Last Name   (Field4)                                                                      
 Field5,                       -- Effective Date    (Field5)                                                                      
 Field6,                       -- File Action     (Field6)                     
 Field7,                       -- File Action Reason   (Field7)                                                                      
 Field8,                       -- Return to work date   (Field8)                                                
 Field9,                           -- Return to work status  (Field9)                                      
 Field10,                             -- End Date      (Field 10)                                                                   
 Field50                       -- Period Type Code    (Field50)                                                                     
 )                                                                      
SELECT DISTINCT                                                   
 @intJobID,                            -- mapJobID                                                                        
 @intJobRunLogID,                         -- mapJobRunLogID                                                                        
 0,                                -- mapDirectionFlag                                                            
 @intSystemID,                          -- mapSystemID                                                                        
 @intClientID,                           -- mapClientID                        
 'D',                            -- mapRecordType                                                                        
 NULL,                             -- mapActionCode                                                                        
 NULL,                             -- mapErrorCode                                                                        
 CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar),               -- KeyField1                    
 'LOA',                              -- KeyField2                          
  Case                                                                          
 WHEN LPT.ShortDescription in ('CA PREGNANCY-PDL') THEN 'PDL'                                                                    
 WHEN LPT.ShortDescription in ('CA CFRA') Then 'CFR' END,              -- KeyField3                                                                    
 RTRIM(Emp.EmployeeID),                       -- Employee Number  (Field1)                                                                      
 RIGHT('00000000' + RTRIM(Ev.EventID), 10),              -- EventID   (Field2)                                                                      
 Emp.FirstName,                          -- First Name  (Filed3)                                                                    
 Emp.LastName,                     -- Last Name  (Filed4)                                                                    
 CONVERT(VARCHAR(8),CAST(ETLS.BeginDate AS DATETIME),112),               -- Effective Date (Field5)                                                                    
 'LOA',                         -- File Action  (Field6)                                                                    
 Case                                                                          
 WHEN LPT.ShortDescription in ('CA PREGNANCY-PDL') THEN 'PDL'                                                                    
 WHEN LPT.ShortDescription in ('CA CFRA ') Then 'CFR' END,         -- File Reason  (Field7)                                                                    
 Case                                                                   
 When Ev.RTWDateTypeCode in ('C','V') Then CONVERT(VARCHAR(8),CAST(Ev.RTWDate AS DATETIME),112) END,   -- Return To Work Date (Field8)                             
 CASE                                                                
 WHEN Ev.RTWDateTypeCode in ('C') THEN 'Confirmed'                                                                  
 WHEN Ev.RTWDateTypeCode in ('V') THEN 'Verified' END,          -- Return To Work Status (Field9)                                             
 CONVERT(VARCHAR(8),CAST(ETLS.BeginDate AS DATETIME),112),         -- End Date   (Field10)                                                                   
 Lv.PeriodTypeCode                   -- Period Type Code (Field50)                                                                  
                                                                       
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
 AND CL.LongDescription like ('%State%')                                                                
 AND LPT.ShortDescription not like ('FMLA')                                                          
 AND LPT.ShortDescription in ('CA PREGNANCY-PDL','CA CFRA')                  
   AND Not Exists (Select * From DataIOGenericFMLA FD2                                                    
 Where FD2.mapJobID = Ev.mapJobID                        
 AND FD2.KeyField1 = CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar)                                                    
 AND FD2.KeyField2 = 'LOA'                                                    
 AND FD2.KeyField3 = 'WCF')                                                       
                                                    
                                                                    
                                                                     
                                                                      
                                                                      
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                                            
                                                                     
               
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                                                       
                                                                    
                                                    
                                                                    
/******************************************************************                                                                        
  FML Details Record Mapping  LOA LAP  #3                                                                    
                                                           
Notes: If the Status of the first (period) leave row being sent on the file is pending then we will send                                                                     
  a LOA Action code and LAP reason code, the effective date that will be sent is the begin date of the                                                                     
  pending leave period.(please note that it is possible that the first row sent for a leave event will                                                                     
  be approved by the time we send it on the file for the first time, so the pending row may never be sent)                                                                     
*******************************************************************/                                                                        
Set @varLogMsg = 'FML Details Record Mapping - LOA LAP'                                                   
                                                                      
                                                                      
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
 Field1,                           -- Employee Number    (Field1)                                                                      
 Field2,                           -- Leave Event Number   (Field2)                                                                 
 Field3,                        -- Employee First Name   (Field3)                                                                      
 Field4,                           -- Employee Last Name   (Field4)                                                                      
 Field5,                           -- Effective Date    (Field5)                                                                      
 Field6,                           -- File Action     (Field6)                                                                      
 Field7,                           -- File Action Reason   (Field7)                                                     
 Field8,                           -- Return to work date (Field8)                                                
 Field9,                           -- Return to work status  (Field9)                                                                    
 Field10,                           -- End Date      (Field 10) - For reference                                                                    
 Field50                           -- Period Type Code                                                                  
                                                                      
 )                                                                      
SELECT DISTINCT                                                                      
 @intJobID,                           -- mapJobID                                                                        
 @intJobRunLogID,                         -- mapJobRunLogID                                                                        
 0,                             -- mapDirectionFlag                                                                        
 @intSystemID,              -- mapSystemID                                                           
 @intClientID,                          -- mapClientID                                                                        
 'D',                            -- mapRecordType                                                                        
 NULL,                            -- mapActionCode                                                                      
 NULL,                            -- mapErrorCode                                                                        
 CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar),              -- KeyField1                                                                        
 'LOA',                            -- KeyField2                                                                        
 'LAP',               -- KeyField3                                                                    
 RTRIM(Emp.EmployeeID),                        -- Employee Number  (Field1)                                                                     
 RIGHT('00000000' + RTRIM(Ev.EventID), 10),                   -- EventID    (Field2)                                                                      
 Emp.FirstName,                          -- First Name   (Filed3)                                                               
 Emp.LastName,                          -- Last Name   (Filed4)                                                                    
 CONVERT(VARCHAR(8),CAST(Lv.BeginDate AS DATETIME),112),               -- Effective Date  (Field5)                                                                    
 'LOA',                            -- File Action   (Field6)                                                                    
 'LAP',                            -- File Reason   (Field7)                                               
 Case                                                                   
 When Ev.RTWDateTypeCode in ('C','V') Then CONVERT(VARCHAR(8),CAST(Ev.RTWDate AS DATETIME),112) END,    -- Return To Work Date (Field8)                                                                    
 Case                                           
 WHEN Ev.RTWDateTypeCode in ('C') THEN 'Confirmed'                                                                  
 WHEN Ev.RTWDateTypeCode in ('V') THEN 'Verified' END,                -- Return To Work Status (Field9)                                          
 CONVERT(VARCHAR(8),CAST(Lv.EndDate AS DATETIME),112),                -- End Date      (Field 10)                                                                  
 Lv.PeriodTypeCode                         -- Period Type Code                                                                   
                            
FROM DataIOFMLEvent Ev                                                                      
 INNER JOIN DataIOFMLEmployee Emp                                                                      
  On Emp.mapJobID   = Ev.mapJobID                       
  And  Emp.PartyID   = Ev.EmployeePartyID                                                                   
 LEFT JOIN DataIOFMLRefReasonForLeave Rfl                                                                  
  ON  Rfl.ID    = Ev.ReasonForLeaveID                                                                       
  AND  Rfl.mapJobID  = @intJobID                                                                    
 INNER JOIN #TmpFullLeave CTLS                                                                    
  on CTLS.EventID = Ev.EventID                                                                    
  --AND CTLS.CurrentLeave = 1                                                                    
 INNER JOIN DataIOFMLLeave LV                                                                    
  ON LV.mapJobID = Emp.mapJobID                                                                    
  AND LV.EventID = Ev.EventID                                                                    
  AND LV.PeriodID = CTLS.PeriodID                                                  
WHERE Emp.mapJobID = @intJobID                                             
 AND ISNULL(Emp.TaxPayerID,'') != ''                                                                    
 AND CTLS.LeaveStatus = 'Pending'                                                
 AND Not Exists (Select *                                                                    
    From #TmpLeaveStatus ETLS                                                                    
    Where ETLS.EventID = LV.EventID                                                                  
    AND ETLS.LeaveStatus = 'Approved'                                                
    And ETLS.PeriodID < Lv.PeriodID)                                                                      
                                                                      
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                                                      
                                                                      
                
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                   
                  
                  
                                                                    
                                                                      
/******************************************************************                                                                        
  FML Details Record Mapping  LOA MAT/MAT   #10/#11                                                                    
                                                                      
Notes: If an Approved leave has a leave reason of pregnancy related  and an approved FML classification                                                             
  and does not have an approved protection for CA CFRA or CA Pregnancy-PDL send an Action of LOA and a reason of MAT                                                             
  with the effective date being the begin date of the earliest approved full leave period with that coding                                                                   
                                                                    
  If an Approved leave has a leave reason of Newborn Mother send an Action of LOA and a reason of PAR with                                                                     
  the effective date being the begin date of the earliest approved full leave period with that coding                                                                    
                                                 
                                                                        
  FML Details Record Mapping  Military Protection   #13/#14                                                                    
                                        
Notes: If an approved leave has a protection of Military MC send an Action of LOA and reason of MCL                                                                    
  with the effective date being the begin date of the earliest approved full leave period with that coding.                                                                    
                
  If an approved leave has a protection of Military send an Action of LOA and a reason of MIL with                                
  the effective date being the begin date of the earliest approved full leave period with that coding                                                                    
                                                                    
                                                                       
  FML Details Record Mapping  LOA PDP   #15                                                                    
                                                                      
Notes: If an approved leave has a classification of Corporate and a leave reason of Domestic Partner then send an Action of LOA and a                                                         
Reason of PDP with the effective date being the begin date of the earliest approved full leave period with that coding                                                                    
                                                                    
                                                                    
*******************************************************************/                                                                        
Set @varLogMsg = 'FML Details Record Mapping - LOA MAT/PAR'                                                  
                                                                      
                                                                      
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
 Field1,                      -- Employee Number (TCS)  (Field1)                                  
 Field2,                           -- Leave Event Number   (Field2)                                                                      
 Field3,                           -- Employee First Name   (Field3)                                                   
 Field4,                           -- Employee Last Name   (Field4)                                                                      
 Field5,                           -- Effective Date    (Field5)                                                                      
 Field6,                           -- File Action     (Field6)                                                                      
 Field7,                           -- File Action Reason   (Field7)                                                                      
 Field8,                           -- Return to work date   (Field8)                                                                      
 Field9,                           -- Return to work status  (Field9)                                                                          
 Field10,      -- End Date      (Field 10)                                                                   
 Field50                           -- Period Type Code    (Field50)                                                                  
 )                       
SELECT DISTINCT                                      
 @intJobID,                           -- mapJobID                                                           
 @intJobRunLogID,                         -- mapJobRunLogID                                                                        
 0,                             -- mapDirectionFlag               
 @intSystemID,                          -- mapSystemID                                                                  
 @intClientID,                          -- mapClientID                                                                        
 'D',                            -- mapRecordType                                                                        
 NULL,                            -- mapActionCode                                                                        
 NULL,                            -- mapErrorCode                                                                        
 CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar),              -- KeyField1                                                        
 'LOA',                            -- KeyField2                                                                        
 Case                                                                          
  WHEN Rfl.ShortDescription in ('MATERNITY', 'PREGNANCY-RELATED') THEN 'MAT'                                                                   
  WHEN Rfl.ShortDescription in ('NEWBORN/MOTHER') Then 'PAR'                       
  WHEN Rfl.ShortDescription = 'MILITARY CAREGIVER' THEN 'MCL'                                                                    
  WHEN Rfl.ShortDescription = 'MILITARY' THEN 'MIL'                                                                     
  ELSE 'PDP'      END,                        -- KeyField3                                             
 RTRIM(Emp.EmployeeID),                        -- Employee Number  (Field1)                                                                      
 RIGHT('00000000' + RTRIM(Ev.EventID), 10),                   -- EventID    (Field2)                                                                      
 Emp.FirstName,                          -- First Name (Filed3)                                                               
 Emp.LastName,                          -- Last Name   (Filed4)                                                                    
 Convert(VARCHAR,CAST(ETLS.BeginDate AS DATETIME),112),                -- Effective Date  (Field5)                                                                    
 'LOA',                            -- File Action   (Field6)                                                                    
 Case                                                                            
  WHEN Rfl.ShortDescription in ('MATERNITY', 'PREGNANCY-RELATED') THEN 'MAT'                                  
  WHEN Rfl.ShortDescription in ('NEWBORN/MOTHER') Then 'PAR'                                                                    
  WHEN Rfl.ShortDescription = 'MILITARY CAREGIVER' THEN 'MCL'                                                                    
  WHEN Rfl.ShortDescription = 'MILITARY' THEN 'MIL'                                                                     
  ELSE 'PDP'      END,                        -- File Reason   (Field7)                                                                    
 Case                                                
 When Ev.RTWDateTypeCode in ('C','V') Then CONVERT(VARCHAR(8),CAST(Ev.RTWDate AS DATETIME),112) END,    -- Return To Work Date (Field8)                                                                           
  Case                                                                   
 WHEN Ev.RTWDateTypeCode in ('C') THEN 'Confirmed'                                                                  
 WHEN Ev.RTWDateTypeCode in ('V') THEN 'Verified' END,                -- Return To Work Status (Field9)                                                                    
 CONVERT(VARCHAR(8),CAST(Lv.EndDate AS DATETIME),112),                -- End Date (Field10)                                                     
 Lv.PeriodTypeCode                         -- Period Type (Field50)                                                                  
                                                                       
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
 Inner Join DataIOFMLLeaveProtectionStatus LPPS                                                                         
 On LV.mapJobId = LPPS.mapJobId                                                                      
 And LV.EventID = LPPS.EventID                                                                      
 And LV.PeriodID = LPPS.PeriodID                                                                
 AND LPPS.ProtectionStatusDescription = 'Approved'                                                                       
 And LV.mapErrorCode Is Null                                                                    
 INNER JOIN #TmpLeaveClassification ETLS                                                                    
  on ETLS.EventID = Ev.EventID                                                       
  And ETLS.ClassificationID = Lv.ClassificationID          --07/08 rs                                                                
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
 AND LPT.ShortDescription NOT IN ('CA CFRA', 'CA PREGNANCY-PDL')                                        
 AND LPT.ShortDescription IN ('FMLA','MILITARY')        -- added line for new line for LOA MAT rule change (Removed NOT)                                                           
 AND (Rfl.ShortDescription in ('MILITARY CAREGIVER','MILITARY','MATERNITY', 'PREGNANCY-RELATED','Newborn/Mother')                                                                    
 OR (Rfl.LongDescription in  ('Corporate') AND Rfl.ShortDescription in ('Domestic Partner')))                                                    
 AND Not Exists (Select * From DataIOGenericFMLA FD2                                                    
 Where FD2.mapJobID = Ev.mapJobID                                                    
 AND FD2.KeyField1 = CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar)                                                 
 AND FD2.KeyField2 = 'LOA'                                                    
 AND FD2.KeyField3 in ('LAP','WCF'))                                                                    
                                                               
                                                                      
                                                              
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                                                      
                                                                     
                           
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                                                      
                                                                   
                                                                
                                                                   
                                   
                                                                    
/******************************************************************                                                                          
  FML Details Record Mapping  RFL - RFL  #19                                                                         
                                                                        
Notes: If a leave event is closed with the last leave period denied and a confirmed RTW date we would send an RFL – RFL                                                                     
  with the confirmed RTW date coded and the Effective date is the end date of the last approved full period +1                                                                     
                                         
  If a leave event is closed and the last approved period is an Intermittent and there is a confirmed RTW date coded,                                                                   
  send an RFL/RFL Action /Reason Code combination with an effective date of date of the Confirmed RTW date                                                                   
                                                                 
  • If the leave event is closed and the last period is full and approved and a  confirmed RTW date is coded,                                                                   
  Send an RFL-RFL with the confirm RTW date as the Effective date                                                                  
                                                                      
*******************************************************************/                                                                          
Set @varLogMsg = 'FML Details Record Mapping - RFL RFL Leave Event Closed'                                                                           
                                                                        
                                                                        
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
 Field1,                          -- Employee Number (TCS) (Field1)                                
 Field2,                          -- Leave Event Number    (Field2)                                                                
 Field3,                          -- Employee First Name   (Field3)                                                                        
 Field4,                          -- Employee Last Name    (Field4)                                                                        
 Field5,                          -- Effective Date   (Field5)                                                                        
 Field6,                          -- File Action  (Field6)                
 Field7,   -- File Action Reason    (Field7)                                                          
 Field8,                          -- Return to work date  (Field8)                                                       
 Field9,                          -- Return to work status  (Field9)                                                                            
 Field10,                          -- End Date      (Field 10) - For reference                                                          
 Field50                                                                     
 )                                                                        
SELECT DISTINCT                                                                        
 @intJobID,                          -- mapJobID                                                                          
 @intJobRunLogID,                        -- mapJobRunLogID                                                                          
 0,                            -- mapDirectionFlag                                                                          
 @intSystemID,                         -- mapSystemID                                                                          
 @intClientID,                         -- mapClientID                                                   
 'D',                           -- mapRecordType                                                          
 NULL,     -- mapActionCode                                                                          
 NULL,                           -- mapErrorCode                                                                          
 CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar),             -- KeyField1                                                             
 'RFL',                           -- KeyField2                                                                        
 'RFL',                           -- KeyField3                                                                    
 RTRIM(Emp.EmployeeID),                       -- Employee Number  (Field1)                                                                     
 RIGHT('00000000' + RTRIM(Ev.EventID), 10),                  -- EventID    (Field2)                                                                        
 Emp.FirstName,                         -- First Name   (Filed3)                                                                      
 Emp.LastName,                         -- Last Name   (Filed4)                                                                  
  CASE                                                                  
 WHEN CFLS.LeaveStatus in ('Denied') THEN CONVERT(VARCHAR(8),CAST(DateADD(Day,1,Lv.EndDate) AS DATETIME),112)                 
 WHEN CFLS.LeaveStatus in ('Approved','Intermittent') THEN CONVERT(VARCHAR(8),CAST(Ev.RTWDate AS DATETIME),112) End,  -- Effective Date  (Field5)     ---------                                                                
 'RFL',                           -- File Action   (Field6)                                                                      
 'RFL',                           -- File Reason   (Field7)                                                                      
 Case                                                                   
 When Ev.RTWDateTypeCode in ('C','V') Then CONVERT(VARCHAR(8),CAST(Ev.RTWDate AS DATETIME),112) END,   -- Return To Work Date (Field8)                                                                   
 CASE                                                                   
 WHEN Ev.RTWDateTypeCode in ('C') THEN 'Confirmed'                                                                  
 WHEN Ev.RTWDateTypeCode in ('V') THEN 'Verified' END,               -- Return To Work Status (Field9)                                                                  
 CONVERT(VARCHAR(8),CAST(Lv.EndDate AS DATETIME),112),               -- End Date (Field10)                                                                  
 Lv.PeriodTypeCode                        -- Period Type Code (Field50)                                                                  
                                        
FROM DataIOFMLEvent Ev                                                                        
 INNER JOIN DataIOFMLEmployee Emp                                                                        
  On Emp.mapJobID   = Ev.mapJobID                                                            
  And  Emp.PartyID   = Ev.EmployeePartyID                                                                        
 LEFT JOIN DataIOFMLRefReasonForLeave Rfl                                                                        
  ON  Rfl.ID    = Ev.ReasonForLeaveID                                                                         
  AND  Rfl.mapJobID  = @intJobID                                                                      
 INNER JOIN #TmpLeaveStatus CTLS                                                          
  on CTLS.EventID = Ev.EventID                                                                      
  AND CTLS.LeaveStatus in ('Denied', 'Approved')                                                
  AND CTLS.PeriodID = (SELECT MAX(CTLS2.PeriodID)                                                                    
   FROM #TmpLeaveStatus CTLS2                                                                      
   Where CTLS2.EventID = Ev.EventID                                                       
    AND CTLS2.LeaveStatus in ('Denied', 'Approved'))                                                                   
 INNER JOIN DataIOFMLLeave LV                                                           
  ON LV.mapJobID = Emp.mapJobID                                                                      
  AND LV.EventID = Ev.EventID                                                                    
  AND LV.PeriodID = CTLS.PeriodID                                                                      
 INNER JOIN #TmpFullLeave CFLS                                           
  on CFLS.EventID = Ev.EventID                                                                      
  AND CFLS.LeaveStatus in ('Denied', 'Approved')                                                                    
  AND CFLS.CurrentLeave = 1                                                                    
WHERE Emp.mapJobID = @intJobID                                                                        
 AND ISNULL(Emp.TaxPayerID,'') != ''                                                                    
 AND Ev.OpenLeaveIndicatorCode = 'C'                                                                    
 AND Ev.RTWDateTypeCode = 'C'       
 AND EV.RTWDate Is Not Null                                                                    
 --AND LV.PeriodTypeCode in ('FULL','INT')                                                                  
                                                                   
                                                   
                                                       
                                                       
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                                                        
                 
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                                                      
                                                        
                                                                  
                                                    
                                                          
/******************************************************************                                                 
Added For ASL reason                                                          
                                                          
If an approved leave period has a classification of State only and any protection other than CA CFRA or CA Pregnancy-PDL send an           
  Action of LOA and a reason of ASL with the effective date being the begin date of the earliest approved full leave period with that coding                                                                  
                                                                  
                                                                    
*******************************************************************/                                                                        
                                                                   
Set @varLogMsg = 'Classification of State and a Protection of CA Pregnancy-PDL - LOA &/PDL/CFR/ASL'                                                                         
                                                                      
                                            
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
 Field1,                             -- Employee Number (TCS)  (Field1)                                                                      
 Field2,  -- Leave Event Number   (Field2)                                                                      
 Field3,                             -- Employee First Name   (Field3)                                                                      
 Field4,                             -- Employee Last Name   (Field4)                                                                      
 Field5,                             -- Effective Date    (Field5)                                                                      
 Field6,                             -- File Action     (Field6)                                                                      
 Field7,                             -- File Action Reason   (Field7)                                                        
 Field8,                             -- Return to work date   (Field8)                                                                      
 Field9,                             -- Return to work status  (Field9)                                                          
 Field10,                             -- End Date      (Field 10)                                                        
 Field50  -- Period Type Code    (Field50)                                                                     
 )                                           
SELECT DISTINCT                                                                      
 @intJobID,                             -- mapJobID                                                                        
 @intJobRunLogID,                           -- mapJobRunLogID                                                                        
 0,                               -- mapDirectionFlag                                                            
 @intSystemID,                            -- mapSystemID                                                                        
 @intClientID,                            -- mapClientID                                                                        
 'D',                              -- mapRecordType                                                                        
 NULL,                            -- mapActionCode                                                                        
 NULL,                              -- mapErrorCode                                                                        
 CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar),                -- KeyField1                                                                        
 'LOA',                              -- KeyField2                                                                        
 'ASL',                              -- KeyField3                                                         
 RTRIM(Emp.EmployeeID),                          -- Employee Number  (Field1)                                                                      
 RIGHT('00000000' + RTRIM(Ev.EventID), 10),                     -- EventID   (Field2)                                                                      
 Emp.FirstName,                            -- First Name  (Filed3)                                                                    
 Emp.LastName,                            -- Last Name  (Filed4)                                                                    
 CONVERT(VARCHAR(8),CAST(ETLS.BeginDate AS DATETIME),112),                 -- Effective Date (Field5)                                                                    
 'LOA',                              -- File Action  (Field6)                                                                    
 'ASL',                              -- File Reason  (Field7)                                                                    
 Case                                              
 When Ev.RTWDateTypeCode in ('C','V') Then CONVERT(VARCHAR(8),CAST(Ev.RTWDate AS DATETIME),112) END,      -- Return To Work Date (Field8)                                                                    
 CASE                                                                   
 WHEN Ev.RTWDateTypeCode in ('C') THEN 'Confirmed'                                                                  
 WHEN Ev.RTWDateTypeCode in ('V') THEN 'Verified' END,                  -- Return To Work Status (Field9)                                                                  
 CONVERT(VARCHAR(8),CAST(ETLS.BeginDate AS DATETIME),112),                 -- End Date   (Field10)                                                                  
 Lv.PeriodTypeCode                           -- Period Type Code (Field50)                                                                  
                                                                       
FROM DataIOFMLEvent Ev                                                                      
 INNER JOIN DataIOFMLEmployee Emp                                                                      
  On Emp.mapJobID   = Ev.mapJobID                                                                      
  And  Emp.PartyID  = Ev.EmployeePartyID                                                                      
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
 AND ISNULL(Emp.TaxPayerID,'') != ''                                                               AND CTLS.LeaveStatus = 'Approved'                                   
 AND CTLS.PeriodTypeCode = 'FULL'                                                                  
 AND CL.LongDescription like ('State')                                                                
 AND LPT.ShortDescription not like ('FMLA')                                                          
 AND LPT.ShortDescription not in ('CA PREGNANCY-PDL','CA CFRA') -- trial                                                    
                                                     
  AND Not Exists (Select * From DataIOGenericFMLA FD2                                                    
 Where FD2.mapJobID = Ev.mapJobID                                                    
 AND FD2.KeyField1 = CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar)               
 AND FD2.KeyField2 = 'LOA'                            
 AND FD2.KeyField3 in ('LAP','WCF'))                                                                      
                                                                    
                                                                     
                                                                      
                                                                      
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                                                      
                                                                     
                                                                      
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                                                      
                             
                                                          
/******************************************************************                                                                          
Notes: If an approved leave period has a classification of FML and does not have a Protection of CA CFRA and does not have                                                                   
 a leave reason of EE Health, Domestic Partner, Pregnancy-Related, Newborn Mother, Foster Care, Military, Newborn Paternity                                                                   
 send an Action code of LOA and a reason code of FMC with the effective date being the begin date of the earliest approved                                                                   
 full leave period with that coding.                                                                  
                                                                    
*******************************************************************/                                                                     
                                                                   
Set @varLogMsg = 'Classification of FML and not a Protection of CA Pregnancy-PDL - LOA/FMC'                                                                 
                                                                      
                                                                      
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
 Field1,                            -- Employee Number (TCS)  (Field1)                                                 
 Field2,                            -- Leave Event Number   (Field2)                                                                      
 Field3,                            -- Employee First Name   (Field3)                                                                      
 Field4,                            -- Employee Last Name   (Field4)                                                                      
 Field5,     -- Effective Date    (Field5)                                                                      
 Field6,                            -- File Action     (Field6)                           
 Field7,                            -- File Action Reason   (Field7)                                                                      
 Field8,                            -- Return to work date   (Field8)                                                                      
 Field9,                            -- Return to work status  (Field9)                                                                          
 Field10,                            -- End Date      (Field 10)                                                                   
 Field50                            -- Period Type Code    (Field50)                                                                  
 )                                                                 
SELECT DISTINCT                                                                      
 @intJobID,                        -- mapJobID                                                                    
 @intJobRunLogID,                      -- mapJobRunLogID                                                                        
 0,                          -- mapDirectionFlag                                                                        
 @intSystemID,                       -- mapSystemID                                                                        
 @intClientID,                       -- mapClientID                                                                        
 'D',                         -- mapRecordType                                                               
 NULL,                         -- mapActionCode                              
 NULL,                         -- mapErrorCode                                                                        
 CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar),           -- KeyField1                                                                        
 'LOA',                         -- KeyField2                                                                        
 'FMC',                         -- KeyField3                                                                    
 RTRIM(Emp.EmployeeID),                     -- Employee Number  (Field1)                               
 RIGHT('00000000' + RTRIM(Ev.EventID), 10),                -- EventID    (Field2)                     
 Emp.FirstName,                       -- First Name   (Filed3)                                                                    
 Emp.LastName,                       -- Last Name   (Filed4)                                                                    
 Convert(VARCHAR,CAST(ETLS.BeginDate AS DATETIME),112),             -- Effective Date  (Field5)                                                                    
 'LOA',                         -- File Action   (Field6)                                              
 'FMC',                         -- File Reason   (Field7)                                                                    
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
 AND Rfl.ShortDescription not in ('EE Health','Domestic Partner', 'Pregnancy-Related', 'Newborn/Mother', 'Foster Care', 'Military', 'Newborn/Paternity')                                                                     
 --AND CL.LongDescription like ('%FML%')                                                                   
 AND CL.LongDescription like ('%FMLA%')                                                                   
 AND LPT.ShortDescription not in ('CA CFRA')                                                     
                                                    
  AND Not Exists (Select * From DataIOGenericFMLA FD2                                                    
 Where FD2.mapJobID = Ev.mapJobID                                                    
 AND FD2.KeyField1 = CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar)                                                    
 AND FD2.KeyField2 = 'LOA'                                                    
 AND FD2.KeyField3 in ('LAP','WCF'))                                                              
                                                               
                                                                     
                                                   
                                                                      
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                                                      
                                                                     
                                                                      
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                                                      
                                                                  
              
                                                                  
                                                                  
/******************************************************************                                                                          
Notes: If an approved leave period has a classification of FML and does not have a concurrent classification of WC and does not have a                                                                   
 Protection of CA CFRA and HAS a leave reason of EE Health, send an Action code of LOA and a reason code of FML with the effective date                                                                   
 being the earliest approved full leave period with that coding.                                                                  
                                                                    
*******************************************************************/                                                                        
                                                                   
Set @varLogMsg = 'Classification of FML NOT WC AND NOT a Protection of CA CFRA AND HAS a leave reason of EE Health - LOA/FML'                                                                         
                                                                      
                                                                      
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
 Field1,                         -- Employee Number (TCS)  (Field1)                                                   
 Field2,                           -- Leave Event Number   (Field2)                                                                      
 Field3,                           -- Employee First Name   (Field3)                      
 Field4,                          -- Employee Last Name   (Field4)                                             
 Field5,                           -- Effective Date    (Field5)                                                                      
 Field6,          -- File Action     (Field6)                                                                      
 Field7,                           -- File Action Reason   (Field7)                                                                      
 Field8,                           -- Return to work date   (Field8)                                                                      
 Field9,                          -- Return to work status  (Field9)                                                                          
 Field10,                              -- End Date      (Field 10)                                                                   
 Field50                           -- Period Type Code    (Field50)                                                                  
 )                                                                      
SELECT DISTINCT                                                                      
 @intJobID,                                     -- mapJobID                                                                        
 @intJobRunLogID,                                  -- mapJobRunLogID                                                                        
 0,                                        -- mapDirectionFlag                                   
 @intSystemID,                                   -- mapSystemID                                                 
 @intClientID,                                   -- mapClientID                                                                        
 'D',                                       -- mapRecordType                                                                        
 NULL,                                       -- mapActionCode                                                                        
 NULL,     -- mapErrorCode                                                                        
 CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar),            -- KeyField1                                                                        
 'LOA',                                      -- KeyField2                                     
 'FML',                                      -- KeyField3                                                                    
 RTRIM(Emp.EmployeeID),                               -- Employee Number  (Field1)                                      
 RIGHT('00000000' + RTRIM(Ev.EventID), 10),                       -- EventID    (Field2)                                                                      
 Emp.FirstName,                         -- First Name   (Filed3)                                                                    
 Emp.LastName,                                   -- Last Name   (Filed4)                                          
 Convert(VARCHAR,CAST(ETLS.BeginDate AS DATETIME),112),                 -- Effective Date  (Field5)                                                                    
 'LOA',                                      -- File Action   (Field6)                                                                    
 'FML',                                      -- File Reason   (Field7)                                                                    
 Case                                                                   
 When Ev.RTWDateTypeCode in ('C','V') Then CONVERT(VARCHAR(8),CAST(Ev.RTWDate AS DATETIME),112) END,  -- Return To Work Date (Field8)                                                                     
 Case                                                                   
 WHEN Ev.RTWDateTypeCode in ('C') THEN 'Confirmed'                                            
 WHEN Ev.RTWDateTypeCode in ('V') THEN 'Verified' END,              -- Return To Work Status (Field9)                                       
 CONVERT(VARCHAR(8),CAST(ETLS.BeginDate AS DATETIME),112),                 -- End Date (Field10)                                                                  
 Lv.PeriodTypeCode                               -- Period Type (Field50)                                                                  
                                                                       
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
 And ETLS.ClassificationID = Lv.ClassificationID          --07/08 rs                                                              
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
 AND Rfl.ShortDescription in ('EE Health')                                                                     
 AND CL.LongDescription like ('%FML%')                                                      
  --AND CL.LongDescription not like ('%State%')                                                                    
 AND CL.LongDescription not like ('%WC%')                                                                   
 AND LPT.ShortDescription not in ('CA CFRA','CA PREGNANCY-PDL' )                                                                
 AND Rfl.ShortDescription not in ('NEWBORN/MOTHER')                                                    
                                                       
  AND Not Exists (Select * From DataIOGenericFMLA FD2                                                    
 Where FD2.mapJobID = Ev.mapJobID                                                    
 AND FD2.KeyField1 = CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar)                                                    
 AND FD2.KeyField2 = 'LOA'                                                    
 AND FD2.KeyField3 in ('LAP','WCF','CFR'))                                                     
                                                                     
                                                                    
                                                                      
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                                                      
                                                                     
                                                                      
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                                                      
                                                                  
                                                            
                                                            
                  
                                                                  
/******************************************************************                                                  
Notes: If an approved leave period has a classification of Corporate and a Protection of G6 Hospitality PLOA then send an Action code of LOA and a                                                                   
 Reason Code of PER with the effective date being the earliest approved full leave period with that coding.                                                                  
             
*******************************************************************/                                                
                                                                   
Set @varLogMsg = 'classification of Corporate and a Protection of G6 Hospitality PLOA then send an Action code of LOA/PER'                                                                         
                                                                      
                                                                      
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
 Field1,  -- Employee Number (TCS)  (Field1)                                                                      
 Field2,  -- Leave Event Number   (Field2)                                                                      
 Field3,  -- Employee First Name   (Field3)                                                                      
 Field4,  -- Employee Last Name   (Field4)                                                                      
 Field5,  -- Effective Date    (Field5)                                                                      
 Field6,  -- File Action     (Field6)                                                                    
 Field7,  -- File Action Reason   (Field7)                               
 Field8,  -- Return to work date   (Field8)                                                                      
 Field9,        -- Return to work status  (Field9)                                                                          
 Field10, -- End Date      (Field 10)                                                                   
 Field50  -- Period Type Code    (Field50)                                                                  
 )                                                 
SELECT DISTINCT                                                                      
 @intJobID,                -- mapJobID                                                                        
 @intJobRunLogID,              -- mapJobRunLogID                                                                        
 0,         -- mapDirectionFlag                                              
 @intSystemID,               -- mapSystemID                                                                        
 @intClientID,              -- mapClientID                                                   
 'D',                 -- mapRecordType                                                                        
 NULL,                 -- mapActionCode                                                                        
 NULL,                 -- mapErrorCode                                                                        
 CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar),               -- KeyField1                                                                        
 'LOA',                 -- KeyField2                               
 'PER',                 -- KeyField3                                                                    
 RTRIM(Emp.EmployeeID),             -- Employee Number  (Field1)                                                                      
 RIGHT('00000000' + RTRIM(Ev.EventID), 10),        -- EventID    (Field2)                                                                      
 Emp.FirstName,               -- First Name   (Filed3)                                                                    
 Emp.LastName,               -- Last Name   (Filed4)                                                                    
 Convert(VARCHAR,CAST(ETLS.BeginDate AS DATETIME),112),     -- Effective Date  (Field5)                                                                    
 'LOA',                 -- File Action   (Field6)                                                                    
 'PER',                 -- File Reason   (Field7)                                                                    
 Case                                                                   
 When Ev.RTWDateTypeCode in ('C','V') Then CONVERT(VARCHAR(8),CAST(Ev.RTWDate AS DATETIME),112) END,   -- Return To Work Date (Field8)                                                                   
 Case                                                                   
 WHEN Ev.RTWDateTypeCode in ('C') THEN 'Confirmed'                                                                  
 WHEN Ev.RTWDateTypeCode in ('V') THEN 'Verified' END,    -- Return To Work Status (Field9)                                                 
 CONVERT(VARCHAR(8),CAST(ETLS.BeginDate AS DATETIME),112),    -- End Date (Field10)                                                                  
 Lv.PeriodTypeCode              -- Period Type (Field50)                                                                  
                                                                       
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
  And ETLS.ClassificationID = Lv.ClassificationID          --07/08 rs                                                      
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
 AND LPT.ShortDescription in ('G6 Hospitality PLOA')                                                                     
 AND CL.LongDescription like ('%Corporate%')                                                    
  AND Not Exists (Select * From DataIOGenericFMLA FD2                                        
 Where FD2.mapJobID = Ev.mapJobID                                                    
 AND FD2.KeyField1 = CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar)                                                    
 AND FD2.KeyField2 = 'LOA'                                                    
 AND FD2.KeyField3 in ('LAP','WCF'))                                                                 
                                                                     
                                                                      
                                                      
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                                                      
                                                                     
                                                    
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg            
                                            
/******************************************************************                                      
                                                                        
  FML Details Record Mapping  PLA RSL                                      
                                      
Notes: If a leave moves from full to Reduced we will send a new row with a new effective date of the                                       
new approved Reduced leave period with an PLA as the action code and RSL as the reason code.  If the                                      
 Confirmed RTW is coded after the Reduced row is sent, we will not send the RTW date change.                                        
 The reduced row would be the last row we would send, unless a new full leave period is approved                                       
 for the same leave. (essentially the employee goes back out on full leave), there would be no                     
 closed row sent when the leave event closes.                                      
*******************************************************************/                                           
Set @varLogMsg = 'Leave moves from Full to Reduced use PLA as the action code and RSL as the reason code'                                                                         
                                 
                                                                      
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
 Field1,  -- Employee Number (TCS)  (Field1)                                                                      
 Field2,  -- Leave Event Number   (Field2)                                                                      
 Field3,  -- Employee First Name   (Field3)                                                                      
 Field4,  -- Employee Last Name   (Field4)                                                                      
 Field5,  -- Effective Date    (Field5)                                                                      
 Field6,  -- File Action     (Field6)                                                                    
 Field7,  -- File Action Reason   (Field7)                                                                      
 Field8,  -- Return to work date   (Field8)                                                                      
 Field9,        -- Return to work status  (Field9)                                                                          
 Field10,       -- End Date      (Field 10)                                                                   
 Field50  -- Period Type Code    (Field50)                                     
 )                                                            
SELECT DISTINCT                                                                      
 @intJobID,        -- mapJobID                                                                        
 @intJobRunLogID,      -- mapJobRunLogID                                                                  
 0,          -- mapDirectionFlag                                                                        
 @intSystemID,       -- mapSystemID                                  
 @intClientID,       -- mapClientID                                                                        
 'D',         -- mapRecordType                                                                        
 NULL,         -- mapActionCode                                                                        
 NULL,         -- mapErrorCode                                                                        
 CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar),     -- KeyField1                           
 'PLA',         -- KeyField2                                                                        
 'RSL',         -- KeyField3                                                           
 RTRIM(Emp.EmployeeID),     -- Employee Number  (Field1)                                                                      
 RIGHT('00000000' + RTRIM(Ev.EventID), 10),      -- EventID    (Field2)                                                                      
 Emp.FirstName,       -- First Name   (Filed3)                                                                    
 Emp.LastName,       -- Last Name   (Filed4)                                                                    
 Convert(VARCHAR,CAST(CTLS.BeginDate AS DATETIME),112),   -- Effective Date  (Field5)                     
 'PLA',         -- File Action   (Field6)                                                                    
 'RSL',         -- File Reason   (Field7)                                                                    
 Case                                                                   
 When Ev.RTWDateTypeCode in ('C','V') Then CONVERT(VARCHAR(8),CAST(Ev.RTWDate AS DATETIME),112) END,   -- Return To Work Date (Field8)                                              
 Case                                                                   
 WHEN Ev.RTWDateTypeCode in ('C') THEN 'Confirmed'                                                                  
 WHEN Ev.RTWDateTypeCode in ('V') THEN 'Verified' END,   -- Return To Work Status (Field9)                                                                    
 CONVERT(VARCHAR(8),CAST(CTLS.EndDate AS DATETIME),112),  -- End Date (Field10)                                                                  
 Lv.PeriodTypeCode      -- Period Type (Field50)                                                                  
                                                               FROM DataIOFMLEvent Ev                                                                      
 INNER JOIN DataIOFMLEmployee Emp                                                                      
  On Emp.mapJobID   = Ev.mapJobID                                                                      
  And  Emp.PartyID   = Ev.EmployeePartyID                                                                      
 LEFT JOIN DataIOFMLRefReasonForLeave Rfl                                                                      
  ON  Rfl.ID    = Ev.ReasonForLeaveID                          
  AND  Rfl.mapJobID  = @intJobID                                                    
 INNER JOIN #TmpLeaveStatus CTLS                                                                    
  on CTLS.EventID = Ev.EventID                                                                    
  AND CTLS.EarliestReduced = 1                                                                    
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
 AND CTLS.PeriodTypeCode = 'RED'                      
 AND Not Exists (Select * From DataIOGenericFMLA FD2         
 Where FD2.mapJobID = Ev.mapJobID                                                    
 AND FD2.KeyField1 = CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar)                                                    
 AND FD2.KeyField2 = 'LOA'                                                    
 AND FD2.KeyField3 in ('LAP','WCF'))                                                                       
                                                                     
                                                                      
                                                                      
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                                                      
                                                                     
                                                                      
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                       
                                      
                                      
                                      
                                      
                                            
                                            
/******************************************************************                                       
                                               
  FML Details Record Mapping  LOA DEN   #16                                                                     
                                                                        
Notes: If a leave event is closed without a confirmed RTW being coded and has had approved period(s),                                                       
we would send LOA –DEN code combination with a date that is equivalent to the end date of the last approved period + 1                                                                      
                                                                    
  FML Details Record Mapping  LOA DEN   #18                                                                    
                                                                        
Notes: If a leave event is cancelled and we have sent a pending row for the leave send an action of RFL and reason of CAN and                                                                     
  the effective date will be the report run date, if it is a leave period that is cancelled and there has been a previously                          
  approved leave row sent, we would not send another row unless the leave is closed or there is another approved period that                                                                     
  would require different Action/Reason codes                                                                      
                                                                      
                                                                    
*******************************************************************/                                                                   
Set @varLogMsg = 'FML Details Record Mapping - LOA DEN Leave Event Closed'                                                                
                                                     
                                      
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
 Field1,       -- Employee Number (TCS)    (Field1)                                                                        
 Field2,       -- Leave Event Number    (Field2)                                                                        
 Field3,       -- Employee First Name   (Field3)                                                                       
 Field4,       -- Employee Last Name    (Field4)                                                                        
 Field5,       -- Effective Date   (Field5)                                                                        
 Field6,       -- File Action  (Field6)                                    
 Field7,       -- File Action Reason    (Field7)                                                                        
 Field8,   -- Return to work date  (Field8)                                                   
 Field9,        -- Return to work status  (Field9)                                                                            
 Field10,       -- End Date      (Field 10) - For reference                                                                  
 Field50                                                                     
 )                                                                        
SELECT DISTINCT                                                                        
 @intJobID,             -- mapJobID                                                                          
 @intJobRunLogID,           -- mapJobRunLogID                                                  
 0,               -- mapDirectionFlag                                                                           
 @intSystemID,            -- mapSystemID                               
 @intClientID,            -- mapClientID                                                                          
 'D',              -- mapRecordType                                                      
 NULL,              -- mapActionCode                                                                          
 NULL,              -- mapErrorCode                                                                          
 CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar),            -- KeyField1                                                                        
 'LOA',              -- KeyField2                                                                  
 'DEN',              -- KeyField3                                                                       
 RTRIM(Emp.EmployeeID),          -- Employee Number  (Field1)                                              
 RIGHT('00000000' + RTRIM(Ev.EventID), 10),     -- EventID    (Field2)                                                                        
 Emp.FirstName,            -- First Name   (Filed3)                                                                      
 Emp.LastName,            -- Last Name   (Filed4)            
 CASE WHEN CFLS.LeaveStatus = 'Approved' AND Ev.RTWDateTypeCode != 'C' THEN             
   (select Convert(VARCHAR(8),CAST(DateAdd(Day,1,MAX(EndDate)) AS DATETIME),112)                                                  
          from DataIOFMLLeave DFML                                                  
          where DFML.mapJobID = EV.mapJobID                                                  
           and DFML.EventID = Ev.EventID                                                  
           And DFML.CurrentStatus = 'Approved')          
  ELSE IsNull(Convert(VARCHAR(8),CAST(TmpPENDates.field5 AS DATE),112),Convert(VARCHAR(8),CAST(EV.LastWorkDate AS DATETIME),112)) END,    -- Effective Date  (Field5),                                                  
                                                                           
   --ISNULL((TmpPENDates.Field5) ,CASE                                                  
   --WHEN CFLS.LeaveStatus = 'Approved' AND Ev.RTWDateTypeCode != 'C' THEN (select Convert(VARCHAR(8),CAST(DateAdd(Day,1,MAX(EndDate)) AS DATETIME),112)                                                  
   --                  from DataIOFMLLeave DFML                                                  
   --                  where DFML.mapJobID = EV.mapJobID                                                  
   --                  and DFML.EventID = Ev.EventID                                                  
   --                  And DFML.CurrentStatus = 'Approved'                                                  
   --                  )                                                                                      
   --WHEN CTLS.LeaveStatus = 'Approved' AND ISNULL(Lv.EndDate,'3000-12-31')= '3000-12-31' Then Convert(VARCHAR(8),CAST(DateAdd(Day,1,Lv.RequestDate) AS DATETIME),112)                                                 
   ----WHEN CTLS.LeaveStatus = 'Approved' Then Convert(VARCHAR(8),CAST(DateAdd(Day,1,Lv.EndDate) AS DATETIME),112)                                  
   --ELSE Convert(VarChar(8),GETDATE(),112) END),   -- Effective Date  (Field5)                                                                        
 'LOA',              -- File Action   (Field6)                                                                      
 'DEN',              -- File Reason   (Field7)                                                                      
 Null,              --CONVERT(VARCHAR(10),CAST(Ev.RTWDate AS DATETIME),101),    -- Return To Work Date (Field8)                                                                      
 Null,              --Return To Work Status (Field9)                                                                      
 CONVERT(VARCHAR (8),CAST(Lv.EndDate AS DATETIME),112),      -- End Date (Field10)                                                                  
 Lv.PeriodTypeCode           -- Ev.RTWDateTypeCode (Field50)                                                                   
                                                                          
FROM DataIOFMLEvent Ev                                                                        
 INNER JOIN DataIOFMLEmployee Emp                                                                        
  On Emp.mapJobID   = Ev.mapJobID                                                                        
  And  Emp.PartyID   = Ev.EmployeePartyID                              
 LEFT JOIN DataIOFMLRefReasonForLeave Rfl                                                                        
  ON  Rfl.ID    = Ev.ReasonForLeaveID                                                                         
  AND  Rfl.mapJobID  = @intJobID                                                        
 INNER JOIN #TmpFullLeave CTLS                                                                      
  on CTLS.EventID = Ev.EventID                                                                      
  --AND CTLS.CurrentLeave = 1                                                                     
 INNER JOIN DataIOFMLLeave LV                                        
  ON LV.mapJobID = Emp.mapJobID                                                                      
  AND LV.EventID = Ev.EventID                                                 
  AND LV.PeriodID = CTLS.PeriodID                                                  
  LEFT JOIN #TmpFullLeave CFLS                                                                      
  on CFLS.EventID = Ev.EventID                                                                      
  AND CFLS.LeaveStatus in ('Approved')                          
  LEFT JOIN #TmpPENDates TmpPENDates                           
  on Ev.EventID = TmpPENDates.Field2 and Ev.mapJobID  = @intJobID                                                                     
  and TmpPENDates.Latest = 1                                                                     
            
                                                      
WHERE Emp.mapJobID = @intJobID                                                    
--AND CTLS.LeaveStatus = 'Denied'            
 AND ISNULL(Emp.TaxPayerID,'') != ''                                                                    
 AND Ev.OpenLeaveIndicatorCode = 'C'                                                            
 AND Not (Ev.RTWDateTypeCode = 'C'                                                            
   And Ev.RTWDate Is Not Null)                                              
 AND (Exists (Select *                                                                    
    From #TmpFullLeave ETLS                                                                    
    Where ETLS.EventID = LV.EventID                                                                  
    AND ETLS.LeaveStatus = 'Approved')                       
    OR TmpPENDates.field2 is not null)                      
                              
                                                                        
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                                                        
                                                    
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                                                       
                                        
/******************************************************************                                                           
  FML Details Record Mapping  LOA DEN   #17                                                                     
                
Notes: If a leave event  is denied (no approved leave periods) we would send the                                                                     
Action of LOA and Reason code of DEN  with the Last Date Worked as the effective date                 
                                                                      
*******************************************************************/                                                                          
Set @varLogMsg = 'FML Details Record Mapping - LOA DEN Leave Event Denied'                                                                           
                                          
                                                                 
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
 Field1,       -- Employee Number (TCS)    (Field1)                                          
 Field2,       -- Leave Event Number    (Field2)                                                                        
 Field3,       -- Employee First Name   (Field3)                                                                        
 Field4,       -- Employee Last Name    (Field4)                                                                        
 Field5,       -- Effective Date   (Field5)                      
 Field6,       -- File Action  (Field6)                                                                        
 Field7,       -- File Action Reason    (Field7)                                                                        
 Field8,       -- Return to work date  (Field8)                                                                        
 Field9     -- Return to work status  (Field9)                                                                  
                                                                    
 )                                                                        
SELECT DISTINCT                                                                        
 @intJobID,             -- mapJobID                                                                    
 @intJobRunLogID,           -- mapJobRunLogID                                      
 0,               -- mapDirectionFlag                                                                   
 @intSystemID,            -- mapSystemID                                                                          
 @intClientID,    -- mapClientID                                                                          
 'D',   -- mapRecordType                                                                          
 NULL,              -- mapActionCode                                                                          
 NULL,              -- mapErrorCode                                                                          
 CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar),            -- KeyField1                                                                        
 'LOA',              -- KeyField2                                                                        
 'DEN',              -- KeyField3                                       
 RTRIM(Emp.EmployeeID),          -- Employee Number  (Field1)                                                                        
 RIGHT('00000000' + RTRIM(Ev.EventID), 10),     -- EventID    (Field2)                                                           
 Emp.FirstName,            -- First Name   (Filed3)                                                                      
 Emp.LastName,            -- Last Name   (Filed4)                                                                       
 --Convert(VARCHAR(8),CAST(EV.LastWorkDate AS DATETIME),112),     -- Effective Date  (Field5)                                                                     
 ISNULL(TmpPENDates.Field5,CASE                   
 WHEN ISNULL(EV.LastWorkDate,'')= '' AND Not ISNULL(Ev.RTWDate,'')= '' Then Convert(VARCHAR(8),CAST(Ev.RTWDate AS DATETIME),112)                                                        
 WHEN ISNULL(EV.LastWorkDate,'')= '' AND ISNULL(Ev.RTWDate,'')= '' Then Convert(VARCHAR(8),CAST(Ev.CreateDate AS DATETIME),112)                                                        
 ELSE Convert(VARCHAR(8),CAST(EV.LastWorkDate AS DATETIME),112) END),    -- Effective Date  (Field5)                                               
 'LOA',              -- File Action   (Field6)         
 'DEN',              -- File Reason   (Field7)                                                      
 Case                                                                   
 When Ev.RTWDateTypeCode in ('C','V') Then CONVERT(VARCHAR(8),CAST(Ev.RTWDate AS DATETIME),112) END,   -- Return To Work Date (Field8)                                                                    
 Case                                                         
 WHEN Ev.RTWDateTypeCode in ('C') THEN 'Confirmed'                                                                  
 WHEN Ev.RTWDateTypeCode in ('V') THEN 'Verified' END    -- Return To Work Status (Field9)                                                                  
                                                                      
FROM DataIOFMLEvent Ev                                                                        
 INNER JOIN DataIOFMLEmployee Emp                                                                        
  On Emp.mapJobID   = Ev.mapJobID                                                                   
  And  Emp.PartyID   = Ev.EmployeePartyID                                                                        
 LEFT JOIN DataIOFMLRefReasonForLeave Rfl                                                                        
  ON  Rfl.ID    = Ev.ReasonForLeaveID                                                       
  AND  Rfl.mapJobID  = @intJobID                                                     LEFT JOIN #TmpLeaveStatus CTLS                                                                      
  on CTLS.EventID = Ev.EventID                                                                      
  AND CTLS.LeaveStatus = 'APPROVED'                                                                  
  Inner Join #TmpFullLeave TFL                                                                  
  ON TFL.EventID = Ev.EventID                                                                  
  AND TFL.CurrentLeave = 1                                                      
   INNER JOIN DataIOFMLLeave LV                                                                      
  ON LV.mapJobID = Emp.mapJobID                                                                      
  AND LV.EventID = Ev.EventID                                                                     
  AND LV.PeriodID = CTLS.PeriodID                      
   LEFT JOIN #TmpPENDates TmpPENDates                           
  on Ev.EventID = TmpPENDates.Field2 and Ev.mapJobID  = @intJobID                                                                     
  and TmpPENDates.Latest = 1                                                              
WHERE Emp.mapJobID = @intJobID                                                        
 AND ISNULL(Emp.TaxPayerID,'') != ''                                                                    
 AND CTLS.EventID is Null                                                                  
 AND TFL.LeaveStatus = 'DENIED'                                                                   
                                                                     
                                                                         
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                                                        
                                                                    
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                                                  
                                
                                
/*********************************************************************                                            
 FML Details Record Mapping  LOA DEN   #23                                                                    
                                                                        
Notes: If a leave event  is denied (no approved leave periods) we would send the           
Action of LOA and Reason code of DEN  with the Last Date Worked as the effective date,                                 
if there is no Last Date Worked use leave request date as the eff date.                                                                      
                                                                      
                                                                    
*******************************************************************/                                                                   
Set @varLogMsg = 'FML Details Record Mapping - LOA DEN Leave Event Closed'                                                                
                                                                        
                                                                        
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
 Field1,       -- Employee Number (TCS)    (Field1)                                                                        
 Field2,       -- Leave Event Number    (Field2)                                   
 Field3,       -- Employee First Name   (Field3)                                       
 Field4,       -- Employee Last Name    (Field4)                                                                        
 Field5,       -- Effective Date   (Field5)                                                                        
 Field6,       -- File Action  (Field6)                                    
 Field7,       -- File Action Reason    (Field7)                                                                       
 Field8,   -- Return to work date  (Field8)                                                                        
 Field9,        -- Return to work status  (Field9)                                                                            
 Field10,       -- End Date      (Field 10) - For reference                                                                  
 Field50                                                                     
 )                                                                        
SELECT DISTINCT                                                                        
 @intJobID,             -- mapJobID                                                                          
 @intJobRunLogID,           -- mapJobRunLogID                     
 0, -- mapDirectionFlag                                                                           
 @intSystemID,            -- mapSystemID                                                                          
 @intClientID,            -- mapClientID                         
  'D',              -- mapRecordType                                                      
 NULL,              -- mapActionCode                                                                          
 NULL,              -- mapErrorCode                                                                          
 CAST(Ev.EventID as Varchar) + Cast(LV.PeriodID AS Varchar),            -- KeyField1                                                                        
 'LOA',              -- KeyField2                                                                        
 'DEN',              -- KeyField3                                                                       
 RTRIM(Emp.EmployeeID),          -- Employee Number  (Field1)                                              
 RIGHT('00000000' + RTRIM(Ev.EventID), 10),     -- EventID    (Field2)                                                        
 Emp.FirstName,            -- First Name   (Filed3)                                                                    
 Emp.LastName,            -- Last Name   (Filed4)                      
 --'TEST3',                                                                        
 ISNULL(TmpPENDates.Field5,CASE                                                    
 WHEN ISNULL(EV.LastWorkDate,'')= '' AND Not ISNULL(Ev.RTWDate,'')= '' Then Convert(VARCHAR(8),CAST(Ev.RTWDate AS DATETIME),112)                                                        
 WHEN ISNULL(EV.LastWorkDate,'')= '' AND ISNULL(Ev.RTWDate,'')= '' Then Convert(VARCHAR(8),CAST(Ev.CreateDate AS DATETIME),112)                                                        
 ELSE Convert(VARCHAR(8),CAST(EV.LastWorkDate AS DATETIME),112) END),    -- Effective Date  (Field5)                       
                       
 --Convert(VARCHAR(8),CAST(ISNULL(Ev.LastWorkDate,Lv.RequestDate) AS DATETIME),112), -- Effective Date  (Field5)                                                                        
 'LOA',              -- File Action   (Field6)                                             
 'DEN',              -- File Reason   (Field7)                
 Null,              --CONVERT(VARCHAR(10),CAST(Ev.RTWDate AS DATETIME),101),    -- Return To Work Date (Field8)                                                                      
 Null,              --Return To Work Status (Field9)                                                                      
 Null, --CONVERT(VARCHAR (8),CAST(Lv.EndDate AS DATETIME),112),      -- End Date (Field10)                                                                  
 Lv.PeriodTypeCode           -- Ev.RTWDateTypeCode (Field50)                                                                   
                                  
FROM DataIOFMLEvent Ev                                                                        
 INNER JOIN DataIOFMLEmployee Emp                                                                        
  On Emp.mapJobID   = Ev.mapJobID                                                                        
  And  Emp.PartyID   = Ev.EmployeePartyID                                                                        
 LEFT JOIN DataIOFMLRefReasonForLeave Rfl                                                                        
  ON  Rfl.ID    = Ev.ReasonForLeaveID                                                 
  AND  Rfl.mapJobID  = @intJobID                                                                    
 INNER JOIN #TmpFullLeave CTLS                                                                      
  on CTLS.EventID = Ev.EventID                                                                      
  AND CTLS.CurrentLeave = 1                                                                     
 INNER JOIN DataIOFMLLeave LV                                                                      
  ON LV.mapJobID = Emp.mapJobID                                                                      
  AND LV.EventID = Ev.EventID                                                             
  AND LV.PeriodID = CTLS.PeriodID                                                  
  INNER JOIN #TmpFullLeave CFLS                                                    
  on CFLS.EventID = Ev.EventID                                                                      
  AND CFLS.LeaveStatus in ('Denied')                      
  LEFT JOIN #TmpPENDates TmpPENDates                           
  on Ev.EventID = TmpPENDates.Field2         
  and Ev.mapJobID  = @intJobID                                                                     
  and TmpPENDates.Latest = 1                                                                    
                                                                  
                                                                       
WHERE Emp.mapJobID = @intJobID                                                    
 AND CTLS.LeaveStatus = 'Denied'                                                                        
 AND ISNULL(Emp.TaxPayerID,'') != ''                                        
 AND Ev.OpenLeaveIndicatorCode = 'C'                                                            
 AND Not (Ev.RTWDateTypeCode = 'C'                                                            
   And Ev.RTWDate Is Not Null)                                                                 
 AND not Exists (Select *                                   
    From #TmpLeaveStatus ETLS                                                                    
    Where ETLS.EventID = LV.EventID                                                                  
    AND ETLS.LeaveStatus = 'Approved')                      
 AND TmpPENDates.Field2 is Null                      
                                                                        
                                                                        
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                                                        
                                                    
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                                          
                                            
                                                                 
                                                                      
END Try                                                                      
                                                                    
Begin Catch                                                                      
                                                                   
  --Get the SP Name from the SysObjects Table                                                                      
 Select @varSPName = Name                                                              
 From SysObjects                                                                      
 Where ID = @@PROCID                                                        
                                                                      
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
                                                     
                                                 
 RAISERROR(@varMessage, 16, 1)                                                                      
                                                                      
End Catch                                                                     
End     
    GO
    Exec Dba.StageToDbo
    GO