Create Procedure [Stage].[sp_TCS_JobLogic_DrPepper_FML]              
      (              
       @intClientID  as int,              
       @intJobID   as int,              
       @intSystemID  as int,              
       @intJobRunLogID  as int,              
       @intTestMode  as int,              
       @intAuditMode  as int,              
       @intTrackChanges as int              
      )              


As              
Begin              

/******************************************************************              
Purpose : This Proc will run job-specific logic for Dr Pepper Snapple Group FML              

Inputs : ClientID              
   JobID              
   TestMode              
   AuditMode              
   TrackChanges              

Returns : None              

Authors : Ray Shannon 01-April-2016              

History :               

Notes :                

*******************************************************************/              

Declare @intError    int              
Declare @varMessage    varchar(255)              
Declare @varSPName    varchar(50)              

Declare @varStoredProc   varchar(200)              
Declare @varLogMsg    varchar(500)              
Declare @vcRegValue    varchar(255)                
Declare @RunDate    VarChar (8)              
Declare @key     varchar(30)                
Declare @intArchiveLoadLogID int              

/*              
 Declare @intClientID  int              
 Declare @intJobID   int              
 Declare @intJobRunLogID  int              
 Declare @intTestMode  int              
 Declare @intAuditMode  int              
 Declare @intTrackChanges int              

 Set  @intClientID  = 20015              
 SET  @intJobID    = 1766              
 SET  @intJobRunLogID  = -1              
 SET  @intTestMode   = 1              
 SET  @intAuditMode  = 0              
 SET  @intTrackChanges = 0              
*/              


Set @varStoredProc = object_name(@@PROCID)            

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
 Set @runDate = Convert (VarChar(8),GetDate(),112)              
End              
Else              
Begin              
 Set @runDate = Convert (VarChar(8),Cast (@vcRegValue As DateTime),112)              
End              

Set @vcRegValue = NULL              

Set @varLogMsg = @varLogMsg + ' - ' +@RunDate              

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                 

If @@ERROR != 0                 
Begin                
 Set @intError = 1                
 Goto ERRORHANDLER                
End              

/*************************************************************************                
 Get Last Load Loag Id              
*************************************************************************/                

Exec sp_mapGetDBRegValue @intClientID,                 
 @intJobID,                 
 'RestoreArchiveFromLoadLogID',                
 @vcRegValue OUTPUT                

Set @intArchiveLoadLogID = IsNull(@vcRegValue,-1)                

/******************************************************************              
Header Record Mapping              
*******************************************************************/              
Set @varLogMsg = 'Header Record Mapping'               

Select @key = 'H'              

Insert Into DataIOGenericFMLA (              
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
 KeyField3)              
Select Distinct        
 @intJobID,                 -- mapJobID              
 @intJobRunLogID,               -- mapJobRunLogID              
 0,                   -- mapDirectionFlag              
 @intSystemID,                -- mapSystemID              
 @intClientID,                -- mapClientID              
 'HD',                  -- mapRecordType              
 NULL,                  -- mapActionCode              
 NULL,                  -- mapErrorCode              
 @key,                  -- KeyField1              
 @key,                  -- KeyField2              
 @key                  -- KeyField3              

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))              

Declare @ExecStatement VarChar(255)              

Declare Csr Cursor Fast_Forward For              
 Select 'Update DataIOGenericFMLA Set ' + FieldName + ' = ''' + HeaderName + ''' Where mapJobID = ' + Cast (@intJobID As Varchar(5))  + ' And mapRecordType = ''HD'''              
 From mapFieldFormats              
 Where mapFileFormatsId = 1773              

Open Csr              

Fetch Next From Csr Into @ExecStatement              

While @@fetch_status = 0              
Begin              
 Exec (@ExecStatement)              
 Fetch Next From Csr Into @ExecStatement              
End              
  Close Csr                
Deallocate Csr               

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg               

If @@ERROR != 0               
Begin              
 Set @intError = 1               
 Goto ERRORHANDLER               
End              

/******************************************************************              
 Create temp table for Protection/Leave Status              
*******************************************************************/              
Set @varLogMsg = 'Create temp table for Protection/Leave Status'               

Select               
 L.EventID,              
 Min(L.BeginDate) As BeginDate,              
 Max(L.EndDate) As EndDate,              
 Max(L.UpdateDate) As UpdateDate,              
 0 As ClassificationID              
Into #TmpLeaveStatus              
From DataIOFMLLeave L              
Where              
   L.mapJobID = @intJobID              
  And L.CancelledIndicatorCode = 'N'              
Group By              
 L.EventID              

Update #TmpLeaveStatus              
 Set ClassificationID = L.ClassificationID              
From #TmpLeaveStatus TS              
Inner Join DataIOFMLLeave L              
 On L.mapJobId = @intJobId              
 And L.EventID  = TS.EventID              
 And L.EndDate = TS.EndDAte              

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))              

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg               

If @@ERROR != 0               
Begin              
 Set @intError = 1               
 Goto ERRORHANDLER               
End              


/******************************************************************              
ReportGroups            
*******************************************************************/ 

Select 
	Emp.mapJobID, 
	Emp.PartyID as EmployeePartyID,
	Max(Cast(Emp.EmployerPartyId as int)) as EmployerPartyId,  
	Null as ReportGroup 
into #Tmp_ReportGroups 
From DataIOFMLEmployee Emp  

LEFT JOIN DataIOFMLPolicyHolderReportGroup RG
   ON RG.mapJobID   = Emp.mapJobID 
   and RG.EmployerPartyId = Emp.EmployerPartyId
   and RG.ReportGroupId = Emp.ReportGroupId      
Where Emp.mapJobID = @intJobID

Group by Emp.mapJobID, 	Emp.PartyID

Update T 
	Set ReportGroup = RG.ShortName 
From #Tmp_ReportGroups T
LEFT JOIN DataIOFMLEmployee Emp
   ON T.mapJobID   = Emp.mapJobID 
   and T.EmployerPartyId = Emp.EmployerPartyId
   and T.EmployeePartyID = Emp.PartyId
LEFT JOIN DataIOFMLPolicyHolderReportGroup RG
   ON RG.mapJobID   = Emp.mapJobID 
   and RG.EmployerPartyId = Emp.EmployerPartyId
   and RG.ReportGroupId = Emp.ReportGroupId



/******************************************************************              
 Detail Record Mapping              
*******************************************************************/              
Set @varLogMsg = 'Detail Record Mapping'               

Insert Into DataIOGenericFMLA (              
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
 Field1,              
 Field2,              
 Field4,              
 Field5,              
 Field6,              
 Field12,              
 Field48,              
 Field49,
 Field60,              
 Field61
-- Field62,              
-- Field63
 )              
Select Distinct              
 @intJobID,             -- mapJobID              
 @intJobRunLogID,       -- mapJobRunLogID              
 0,                     -- mapDirectionFlag              
 @intSystemID,          -- mapSystemID              
 @intClientID,          -- mapClientID              
 'DT',                  -- mapRecordType              
 NULL,                  -- mapActionCode              
 NULL,                  -- mapErrorCode              
 Emp.mapClientId,       -- KeyField1              
 Ev.EventId,       -- KeyField2              
 Ev.EmployeePartyID,    -- KeyField3            
 Ev.EventId,   -- Unique ID              
 Null,                  -- Record Type              
 Null,                  -- Effective Date              
 Null,                  -- Action              
 Null,                  -- Action Reason              
 RTrim (Emp.TaxPayerID),-- SSN_SIN              
 Null,                  -- Wage Type              
 Null                   -- Payment   
 
 ,RG.EmployerPartyId
 ,RG.ReportGroup
 
From DataIOFMLEvent Ev              
Inner Join DataIOFMLEmployee Emp              
 On Ev.mapJobID = Emp.mapJobID              
 And Ev.EmployeePartyID = Emp.PartyId              
Left Outer Join dwMapRecord8 dw              
 On dw.mapJobID = Ev.mapJobID              
 And dw.mapDirectionFlag = Ev.mapDirectionFlag              
 And dw.TaxpayerIdentifier = Emp.TaxPayerID       

/********************************************** 
--  TASK0297857 
**********************************************/
--LEFT JOIN DataIOFMLPolicyHolderReportGroup RG
--   ON RG.mapJobID   = Emp.mapJobID 
--   and RG.EmployerPartyId = Emp.EmployerPartyId
--   and RG.ReportGroupId = Emp.ReportGroupId

LEFT JOIN #Tmp_ReportGroups RG
ON RG.mapJobID   = Emp.mapJobID 
 and RG.EmployeePartyID = Emp.PartyId
 and RG.EmployerPartyId = Emp.EmployerPartyId
 
/**********************************************/

Where Ev.mapJobID = @intJobID              
 And Ev.OpenLeaveIndicatorCode In ('C','O')              
 And IsNull(Ev.ClosedReasonCode,'') <> 'ERROR'              


/********************************************** 
--  TASK0297857 
**********************************************/
 	And 
	(
	RG.EmployerPartyId = 459763
	Or ( RG.EmployerPartyId = 1676643 and RG.ReportGroup in (3,4,5,6,7,8,9,10))
	)
/**********************************************/

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))              

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg               

If @@ERROR != 0               
Begin              
 Set @intError = 1               
 Goto ERRORHANDLER               
End              

/******************************************************************              
 Detail Mapping - 1 -  Confirmed RTW Date              
*******************************************************************/              
Set @varLogMsg = 'Detail Mapping - 1 - Confirmed RTW Date'         

/* This is the new temp table code*/        
Select Max (H2.mapArchiveEndLogId) as MaxMapArchiveEndLogID,        
H2.KeyField1,        
H2.KeyField2,        
H2.KeyField3        
into #MaxMapArchiveEndLogIDs        
From ArchiveDataIOGenericFMLAHistory H2              
Where  H2.mapJobID = @intJobID             
And H2.mapArchiveEndLogID <= @intArchiveLoadLogID        
group by H2.KeyField1,        
H2.KeyField2,        
H2.KeyField3        


CREATE NONCLUSTERED INDEX ix_MaxMapArchiveEndLogIDs_KeyFields
on #MaxMapArchiveEndLogIDs ([KeyField1],[KeyField2],[KeyField3],[MaxMapArchiveEndLogID])

--- 7/3/18

create table #FMLAHistory
(
	mapJobID int,
	KeyField1 varchar(255),
	KeyField2 varchar(255),
	KeyField3 varchar(255),
	Field2 varchar(255),
	Field4 varchar(255),
	Field5 varchar(255),
	Field6 varchar(255),
	Field48 varchar(255),
	Field49 varchar(255),
	mapArchiveBeginLogID int,
	mapArchiveEndLogID int
)

insert into #FMLAHistory
select mapJobID,
		KeyField1, 
		KeyField2, 
		KeyField3,
		Field2,
		Field4,
		Field5,
		Field6,
		Field48,
		Field49,
		mapArchiveBeginLogID,
		mapArchiveEndLogID
from ArchiveDataIOGenericFMLAHistory
where mapJobID = @intJobID



--- 7/3/18


Update DataIOGenericFMLA              
 Set Field2 = 'RTW',              
  Field4 = Replace (Convert (Char(10),Cast (Ev.RTWDate As DateTime), 111),'/','-'),   -- EfectiveDate              
  Field5 = 'RL',                    -- Action              
  Field6 = 'RA'      -- Action Reason              
From DataIOGenericFMLA D              
 Inner Join DataIOFMLEvent Ev              
  On D.mapJobID = Ev.mapJobID              
  And D.KeyField2 = Ev.EventID        
 left join #MaxMapArchiveEndLogIDs maxMapID        
      on D.KeyField1 =  maxMapID.KeyField1        
            and D.KeyField2 = maxMapID.KeyField2        
            and D.KeyField3 = maxMapID.KeyField3              
Left Outer Join #FMLAHistory H              
 On H.mapJobId = D.mapJobId              
  And H.KeyField1 = D.KeyField1              
  And H.KeyField2 = D.KeyField2              
  And H.KeyField3 = D.KeyField3        
  And maxMapID.MaxMapArchiveEndLogID between H.mapArchiveBeginLogID and H.mapArchiveEndLogID              
  --And (Select Max (H2.mapArchiveEndLogId) From ArchiveDataIOGenericFMLAHistory H2              
  --  Where  H2.mapJobID = H.mapJobId              
  --  And H2.KeyField1 = H.KeyField1              
  --  And H2.KeyField2 = H.KeyField2              
  --  And H2.KeyField3 = H.KeyField3              
  --  And H2.mapArchiveEndLogID <= @intArchiveLoadLogID) Between H.mapArchiveBeginLogID and H.mapArchiveEndLogID          
  --And (Select MaxMapArchiveEndLogID From #MaxMapArchiveEndLogIDs H2              
  --  Where H2.KeyField1 = H.KeyField1              
  --  And H2.KeyField2 = H.KeyField2              
  --  And H2.KeyField3 = H.KeyField3              
  --  ) Between H.mapArchiveBeginLogID and H.mapArchiveEndLogID            
  And H.Field5 In ('LN')              
  And H.Field6 In ('ST','FM')              
Where D.mapJobID = @intJobID              
 And D.mapRecordType = 'DT'              
 And D.Field5 Is Null              
 And Ev.RTWDateTypeCode = 'C'              
 And Convert (Char(10),Cast (Ev.RTWDate As DateTime), 112) <= @RunDate              
 And H.KeyField1 Is Not Null              
   /*or Not Exists (Select *              
      From ArchiveDataIOGenericFMLAHistory H2              
      Where H2.mapJobId = D.mapJobId              
       And H2.mapArchiveBeginLogID <= @intArchiveLoadLogID And H2.mapArchiveEndLogID >= @intArchiveLoadLogID))      */        

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))              

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg               

If @@ERROR != 0               
Begin              
 Set @intError = 1               
 Goto ERRORHANDLER               
End              

/******************************************************************              
 Detail Mapping - 2 - Start Recprds - STD              
*******************************************************************/              
Set @varLogMsg = 'Detail Mapping - 2 - Start Records - STD'              

Update DataIOGenericFMLA              
 Set Field2 = 'LOA',              
  Field4 = Replace (Convert (Char(10),Cast (L.BeginDate As DateTime), 111),'/','-'),   -- EfectiveDate              
  Field5 = 'LN',                    -- Action              
  Field6 = 'ST'                    -- Action Reason              
From DataIOGenericFMLA D              
 Inner Join DataIOFMLEvent Ev              
  On D.mapJobID = Ev.mapJobID              
  And D.KeyField2 = Ev.EventID              
 Inner Join #TmpLeaveStatus L On L.EventID = Ev.EventID              
 Left Outer Join DataIOFMLRefLeaveClassification CL              
  On CL.mapJobID = D.mapJobID              
  And CL.ClassificationID = L.ClassificationID              
Where D.mapJobID = @intJobID              
 And D.mapRecordType = 'DT'              
 And D.Field5 Is Null              
 And Ev.RTWDateTypeCode <> 'O'              
 And Ev.OpenLeaveIndicatorCode = 'O'              
 And IsNull (Ev.RTWDateTypeCode,'') <> 'C'              
 And CharIndex ('STD',CL.LongDescription) > 0              

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))              

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg               

If @@ERROR != 0               
Begin              
 Set @intError = 1               
 Goto ERRORHANDLER               
End              

/******************************************************************              
 Detail Mapping - 3 - Start Recprds - non-STD              
*******************************************************************/              
Set @varLogMsg = 'Detail Mapping - 3 - Start Records - non-STD'              

Update DataIOGenericFMLA             
 Set Field2 = 'LOA',     
  Field4 = Replace (Convert (Char(10),Cast (L.BeginDate As DateTime), 111),'/','-'),   -- EfectiveDate              
  Field5 = 'LN',                    -- Action              
  Field6 = 'FM'                    -- Action Reason              
From DataIOGenericFMLA D              
 Inner Join DataIOFMLEvent Ev              
  On D.mapJobID = Ev.mapJobID              
  And D.KeyField2 = Ev.EventID              
 Inner Join #TmpLeaveStatus L              
  On  L.EventID = Ev.EventID              
 Left Outer Join DataIOFMLRefLeaveClassification CL              
  On CL.mapJobID = Ev.mapJobID              
  And CL.ClassificationID = L.ClassificationID              
Where D.mapJobID = @intJobID              
 And D.mapRecordType = 'DT'              
 And D.Field5 Is Null              
 And Ev.RTWDateTypeCode <> 'O'              
 And Ev.OpenLeaveIndicatorCode = 'O'              
 And IsNull (Ev.RTWDateTypeCode,'') <> 'C'              
 And CharIndex ('STD',CL.LongDescription) = 0              

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))              

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg               

If @@ERROR != 0               
Begin              
 Set @intError = 1               
 Goto ERRORHANDLER               
End              

/******************************************************************              
 Detail Mapping - 4 - Closed Non-confirmed RTW Date              
*******************************************************************/              
Set @varLogMsg = 'Detail Mapping - 4 - Closed Non-confirmed RTW Date'              

Update DataIOGenericFMLA              
 Set Field2 = 'LOA',              
  Field4 = Replace (Convert (Char(10),Cast (Case When Year(L.EndDate) > 2100 Then Ev.UpdateDate Else L.EndDate End As DateTime), 111),'/','-'), -- EfectiveDate              
  Field5 = 'LN',                    -- Action              
  Field6 = 'CD'                    -- Action Reason              
From DataIOGenericFMLA D              
Inner Join DataIOFMLEvent Ev              
 On D.mapJobID = Ev.mapJobID              
  And D.KeyField2 = Ev.EventID              
Inner Join #TmpLeaveStatus L              
 On  L.EventID = Ev.EventID        
left join #MaxMapArchiveEndLogIDs maxMapID        
      on D.KeyField1 =  maxMapID.KeyField1        
            and D.KeyField2 = maxMapID.KeyField2        
            and D.KeyField3 = maxMapID.KeyField3               
Left Outer Join #FMLAHistory H              
 On H.mapJobId = D.mapJobId              
  And H.KeyField1 = D.KeyField1              
  And H.KeyField2 = D.KeyField2   
  And H.KeyField3 = D.KeyField3        
  And maxMapID.MaxMapArchiveEndLogID between H.mapArchiveBeginLogID and H.mapArchiveEndLogID              
  --And (Select Max (H2.mapArchiveEndLogId) From ArchiveDataIOGenericFMLAHistory H2              
  --  Where  H2.mapJobID = H.mapJobId              
  --  And H2.KeyField1 = H.KeyField1              
  --  And H2.KeyField2 = H.KeyField2              
  --  And H2.KeyField3 = H.KeyField3              
  --  And H2.mapArchiveEndLogID <= @intArchiveLoadLogID) Between H.mapArchiveBeginLogID and H.mapArchiveEndLogID          
 --And (Select MaxMapArchiveEndLogID From #MaxMapArchiveEndLogIDs H2              
 --   Where H2.KeyField1 = H.KeyField1              
 --   And H2.KeyField2 = H.KeyField2              
 --   And H2.KeyField3 = H.KeyField3              
 --   ) Between H.mapArchiveBeginLogID and H.mapArchiveEndLogID            
  And H.Field5 = 'LN'              
  And H.Field6 In ('ST','FM')              
Where D.mapJobID = @intJobID              
 And D.mapRecordType = 'DT'              
 And D.Field5 Is Null              
 And Ev.RTWDateTypeCode <> 'C'              
 And Ev.OpenLeaveIndicatorCode = 'C'              
 And Convert (Char(10),Cast (Case When Year(L.EndDate) > 2100 Then Ev.UpdateDate Else L.EndDate End As DateTime), 112) <= @RunDate              
 And H.KeyField1 Is Not Null              
   --or Not Exists (Select *              
   --   From ArchiveDataIOGenericFMLAHistory H2              
   --   Where H2.mapJobId = D.mapJobId              
   --    And H2.mapArchiveBeginLogID <= @intArchiveLoadLogID And H2.mapArchiveEndLogID >= @intArchiveLoadLogID))              

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))              

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg               

If @@ERROR != 0               
Begin              
 Set @intError = 1               
 Goto ERRORHANDLER               
End              

/******************************************************************              
 Detail Mapping - 5 -  Update Blank Records              
*******************************************************************/              
Set @varLogMsg = 'Detail Mapping - 5 -  Update Blank Records'              

Update DataIOGenericFMLA              
 Set Field2 = H.Field2,              
  Field4 = H.Field4,              
  Field5 = H.Field5,              
  Field6 = H.Field6,              
  Field48 = H.Field48,              
  Field49 = H.Field49              
From DataIOGenericFMLA D              
Inner Join #FMLAHistory H              
 On H.mapJobId = D.mapJobId              
  And H.KeyField1 = D.KeyField1              
  And H.KeyField2 = D.KeyField2              
  And H.KeyField3 = D.KeyField3              
  And H.mapArchiveBeginLogID <= @intArchiveLoadLogID              
  And H.mapArchiveEndLogID >= @intArchiveLoadLogID              
Where D.mapJobID = @intJobID              
 And D.Field2 Is Null              
 And D.mapRecordType = 'DT'              

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))              

Delete DataIOGenericFMLA              
Where mapJobID = @intJobID              
 And Field2 Is Null  
 And mapRecordType = 'DT'                   

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg               

If @@ERROR != 0               
Begin              
 Set @intError = 1               
 Goto ERRORHANDLER               
End              

/******************************************************************              
 Detail Mapping - 6 - Payments              
*******************************************************************/              
/*Set @varLogMsg = 'Detail Mapping - 6 - Payments'              

Insert Into DataIOGenericFMLA (         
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
 Field1,              
 Field2,              
 Field12,              
 Field48,              
 Field49)              
Select Distinct              
 @intJobID,                 -- mapJobID              
 @intJobRunLogID,               -- mapJobRunLogID            
 0,                   -- mapDirectionFlag              
 @intSystemID,                -- mapSystemID              
 @intClientID,                -- mapClientID              
 'DT',                  -- mapRecordType              
 NULL,                  -- mapActionCode              
 NULL,                  -- mapErrorCode              
 CP.mapClientId,                -- KeyField1              
 Case              
  When Len(C.SourceSystemClaimID) > 9 Then SubString(C.SourceSystemClaimID, 2, Len(C.SourceSystemClaimID) - 1)                
  Else Replace(Str(C.SourceSystemClaimID, 9), ' ','0')                
 End,                  -- KeyField2              
 CP.ClaimPaymentID,               -- KeyField3              
 Case              
  When Len(C.SourceSystemClaimID) > 9 Then SubString(C.SourceSystemClaimID, 2, Len(C.SourceSystemClaimID) - 1)                
  Else Replace(Str(C.SourceSystemClaimID, 9), ' ','0')                
 End,             -- Unique ID              
 'CER',             -- RecordType              
 Replace(ME.SSN,'-',''),         -- SSN                
 '1090',             -- Wage Type              
 Case              
  When CP.ClaimPaymentAmount < 0 Then              
   Cast (Abs(CP.ClaimPaymentAmount) As VarChar(12)) + '-'              
 Else              
  Cast (CP.ClaimPaymentAmount As VarChar(13))              
 End              -- Payment              
 From DataIOClaimPayment CP                
 Inner Join DataIOClaim C                
  On CP.ClaimID = C.ClaimID                
  And CP.SubscriberID = C.SubscriberID                
  And CP.mapJobID = C.mapJobID                
 Inner Join DataIOMember ME                
  On CP.SubscriberID = ME.SubscriberID                
  And CP.mapJobID = ME.mapJobID                
 Inner Join DataIOIndividualAgreement IA                  
  On C.SubscriberID = IA.SubscriberID                  
  And C.ClaimID = IA.ClaimID                    
  And C.mapJobID = IA.mapJobID                
 Where CP.mapJobID = @intJobId              
  And CP.ClaimPaymentAmount <> 0              
  And Convert(VarChar(8),CP.BeginRowDate,112) >= Convert(VarChar(8),DateAdd(day,-6,cast (@RunDate As DateTime)),112)              
  --And IA.PolicyId = '00135725'              

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))              

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg               

If @@ERROR != 0               
Begin              
 Set @intError = 1               
 Goto ERRORHANDLER               
End              
*/              
/******************************************************************              
 Detail Mapping - 7 - Non-FMLA Payments Start              
*******************************************************************/              
/*Set @varLogMsg = 'Detail Mapping - 7 - Non-FMLA Payments Start'              

Insert Into DataIOGenericFMLA (              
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
 Field1,              
 Field2,              
 Field4,              
 Field5,    
 Field6,         
 Field12,    
 Field48,              
 Field49)              
Select Distinct              
 @intJobID,                 -- mapJobID              
 @intJobRunLogID,               -- mapJobRunLogID              
 0,                   -- mapDirectionFlag              
 @intSystemID,                -- mapSystemID              
 @intClientID,                -- mapClientID              
 'DT',                  -- mapRecordType              
 NULL,                  -- mapActionCode              
 NULL,                  -- mapErrorCode              
 C.mapClientId,    -- KeyField1              
 Case              
  When Len(C.SourceSystemClaimID) > 9 Then SubString(C.SourceSystemClaimID, 2, Len(C.SourceSystemClaimID) - 1)                
  Else Replace(Str(C.SourceSystemClaimID, 9), ' ','0')                
 End,                  -- KeyField2              
 Case              
  When Len(C.SourceSystemClaimID) > 9 Then SubString(C.SourceSystemClaimID, 2, Len(C.SourceSystemClaimID) - 1)                
  Else Replace(Str(C.SourceSystemClaimID, 9), ' ','0')                
 End,                  -- KeyField3              
 Case              
  When Len(C.SourceSystemClaimID) > 9 Then SubString(C.SourceSystemClaimID, 2, Len(C.SourceSystemClaimID) - 1)                
  Else Replace(Str(C.SourceSystemClaimID, 9), ' ','0')                
 End,                  -- Unique ID              

 'LOA',                  -- Record Type              
 Case              
  When CS.ClaimStatusReasonCode = 'RECUR' Then              
   Replace (Convert (Char(10),CS.ClaimStatusEffectiveDate, 111),'/','-')              
  Else               
   Replace (Convert (Char(10),Cast (CI.DisabilityBeginDate As DateTime), 111),'/','-')              
 End,                  -- Effective Date              
 'LN',                  -- Action              
 'ST',                  -- Action Reason              
 Replace(ME.SSN,'-',''),              -- SSN                
 Null,                  -- Wage Type              
 Null                  -- Payment              
From DataIOClaim C              
Inner Join DataIOSTDClaimCoverage STD              
 On STD.mapJobId = C.mapJobId              
 And STD.ClaimId = C.ClaimId              
Inner Join DataIOClaimantInfo CI              
 On CI.mapJobId = C.mapJobId              
 And CI.ClaimID = C.ClaimId              
Inner Join DataIOMember ME                
 On C.SubscriberID = ME.SubscriberID                
 And C.mapJobID = ME.mapJobID                
Inner Join DataIOFMLEmployee Emp              
 On C.mapJobID = Emp.mapJobID              
  And Replace(ME.SSN,'-','') = Emp.TaxPayerID              
Inner Join DataIOIndividualAgreement IA                  
 On C.SubscriberID = IA.SubscriberID                  
 And C.ClaimID = IA.ClaimID                  
 And C.mapJobID = IA.mapJobID                
Left Outer Join DataIOFMLEvent Ev              
 On Ev.mapJobID = C.mapJobID              
 And Ev.EmployeePartyID = Emp.PartyID              
 And Ev.EndDate = (Select Max  (Ev2.EndDate) From DataIOFMLEvent Ev2              
       Where Ev2.mapJobID = Ev.mapJobID    
      And Ev2.EmployeePartyID = Ev.EmployeePartyID )              
Left Outer Join DataIOClaimStatus CS              
On C.SubscriberID = CS.SubscriberID                  
 And C.ClaimID = CS.ClaimID                  
 And C.mapJobID = CS.mapJobID                  
 And C.mapDirectionFlag = CS.mapDirectionFlag                 
Where C.mapJobID = @intJobId              
 And Convert(VarChar(8),C.BeginRowDate,112) >= Convert(VarChar(8),DateAdd(day,-6,cast (@RunDate As DateTime)),112)              
 And (   Ev.EventID Is Null              
   or Ev.EndDate  < C.ClaimReceiveDate              
   or (    Ev.OpenLeaveIndicatorCode = 'C'              
    And Ev.RTWDateTypeCode = 'P'              
    And Ev.ClosedReasonCode = 'DEN'      
    And CS.ClaimStatusEventCode = 'OP'   
    And CS.BeginRowDate >= DateAdd(day,-6,cast (@RunDate As DateTime))              
    And CS.EndRowDate >= @RunDate)              
   or (    Ev.OpenLeaveIndicatorCode <> 'C'              
    And Ev.RTWDateTypeCode = 'C'              
   And CS.ClaimStatusReasonCode = 'RECUR'              
    And CS.BeginRowDate >= DateAdd(day,-14,cast (@RunDate As DateTime))              
    And CS.EndRowDate >= @RunDate))              
 And ( (Select DateDiff (dd,Min (CPS.BatchCycleDate),@RunDate)              
    From DataIOClaimPaymentStatus CPS                
    Where C.ClaimID = CPS.ClaimID                
    And C.SubscriberID = CPS.SubscriberID                
    And C.mapJobID = CPS.mapJobID)<= 6              
   or CS.ClaimStatusReasonCode = 'RECUR')              
 And CI.DisabilityBeginDate Is Not Null              

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))              

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg               

If @@ERROR != 0               
Begin              
 Set @intError = 1               
 Goto ERRORHANDLER               
End              
*/              
/******************************************************************              
 Detail Mapping - 8 - Moved To LTD Claims              
*******************************************************************/              
Set @varLogMsg = 'Detail Mapping - 8 - Moved To LTD Claims'              

Insert Into DataIOGenericFMLA (              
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
 Field1,              
 Field2,              
 Field4,              
 Field5,              
 Field6,              
 Field12,              
 Field48,              
 Field49,
 Field60,              
 Field61
 )              
Select Distinct              
 @intJobID,                 -- mapJobID              
 @intJobRunLogID,   -- mapJobRunLogID              
 0,                   -- mapDirectionFlag              
 @intSystemID,                -- mapSystemID              
 @intClientID,                -- mapClientID              
 'DT',                  -- mapRecordType              
 NULL,                  -- mapActionCode              
 NULL,                  -- mapErrorCode              
 C.mapClientId,                -- KeyField1              
 Case              
  When Len(C.SourceSystemClaimID) > 9 Then SubString(C.SourceSystemClaimID, 2, Len(C.SourceSystemClaimID) - 1)                
  Else Replace(Str(C.SourceSystemClaimID, 9), ' ','0')                
 End,                  -- KeyField2              
 Case              
  When Len(C.SourceSystemClaimID) > 9 Then SubString(C.SourceSystemClaimID, 2, Len(C.SourceSystemClaimID) - 1)                
  Else Replace(Str(C.SourceSystemClaimID, 9), ' ','0')                
 End,         -- KeyField3              
 Case              
  When Len(C.SourceSystemClaimID) > 9 Then SubString(C.SourceSystemClaimID, 2, Len(C.SourceSystemClaimID) - 1)                
  Else Replace(Str(C.SourceSystemClaimID, 9), ' ','0')                
 End,                  -- Unique ID              

 'LOA',                  -- Record Type              
 Replace (Convert (Char(10),DateAdd (dd,1,LTD.UserEliminationPeriodEndDate), 111),'/','-'), -- Effective Date              
 'LN',                  -- Action              
 'LT',                  -- Action Reason              
 Replace(ME.SSN,'-',''),              -- SSN                
 Null,                  -- Wage Type              
 Null                  -- Payment              
 
 ,RG.EmployerPartyId
 ,RG.ReportGroup
 
From DataIOClaim C              
Inner Join DataIOLTDClaimCoverage LTD              
 On LTD.mapJobId = C.mapJobId              
 And LTD.ClaimId = C.ClaimId              
Inner Join DataIOClaimantInfo CS              
 On CS.mapJobId = C.mapJobId              
 And CS.ClaimID = C.ClaimId              
Inner Join DataIOMember ME                
 On C.SubscriberID = ME.SubscriberID                
 And C.mapJobID = ME.mapJobID                
Inner Join DataIOFMLEmployee Emp              
 On C.mapJobID = Emp.mapJobID              
  And Replace(ME.SSN,'-','') = Emp.TaxPayerID              
Inner Join DataIOIndividualAgreement IA                  
 On C.SubscriberID = IA.SubscriberID                  
 And C.ClaimID = IA.ClaimID                  
 And C.mapJobID = IA.mapJobID                
Inner Join DataIOFMLEvent Ev           
 On Ev.mapJobID = C.mapJobID              
 And Ev.EmployeePartyID = Emp.PartyID         
/********************************************** 
--  TASK0297857 
**********************************************/
--LEFT JOIN DataIOFMLPolicyHolderReportGroup RG
--   ON RG.mapJobID   = Emp.mapJobID 
--   and RG.EmployerPartyId = Emp.EmployerPartyId
--   and RG.ReportGroupId = Emp.ReportGroupId
/**********************************************/ 

LEFT JOIN #Tmp_ReportGroups RG
ON RG.mapJobID   = Emp.mapJobID 
 and RG.EmployeePartyID = Emp.PartyId
 and RG.EmployerPartyId = Emp.EmployerPartyId    
     
Where C.mapJobID = @intJobID              
 And Exists (Select *              
   From DataIOClaimPaymentStatus CPS                
   Where C.ClaimID = CPS.ClaimID                
   And C.SubscriberID = CPS.SubscriberID                
   And C.mapJobID = CPS.mapJobID)              
 And LTD.UserEliminationPeriodEndDate Is Not Null              
 /********************************************** 
--  TASK0297857 
**********************************************/
 	And 
	(
	RG.EmployerPartyId = 459763
	Or ( RG.EmployerPartyId = 1676643 and RG.ReportGroup in (3,4,5,6,7,8,9,10))
	)
/**********************************************/

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))              

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg               

If @@ERROR != 0               
Begin              
Set @intError = 1               
 Goto ERRORHANDLER               
End              

/******************************************************************                
  Trailer Record Mapping                
*******************************************************************/                
Set @varLogMsg = 'Trailer Record Mapping'                 

Select @key = 'T'  

Insert Into DataIOGenericFMLA (              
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
 Field1)              
Select Distinct                
 @intJobID,              -- mapJobID                
 @intJobRunLogID,            -- mapJobRunLogID                
 0,                -- mapDirectionFlag                
 @intSystemID,             -- mapSystemID                
 @intClientID,             -- mapClientID                
 'TR',               -- mapRecordType                
 NULL,               -- mapActionCode                
 NULL,               -- mapErrorCode                
 @key,               -- KeyField1                
 @key,               -- KeyField2                
 @key,               -- KeyField3              
 'TR'               -- RecordType              

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))              
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                 

If @@ERROR != 0              
 Begin              
  Set @intError = 1         
  Goto ERRORHANDLER                  
 End              

Return      

ErrorHandler:  
 --Get the SP Name            
 Select @varSPName = object_name(@@PROCID)              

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

 Return              

End   
GO
DBA.StageTODBO
GO
