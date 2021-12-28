Create Procedure stage.sp_TCS_JobLogic_HCALawson
						(
							@intClientID		as int,
							@intJobID			as int,
							@intSystemID		as int,
							@intJobRunLogID		as int,
							@intTestMode		as int,
							@intAuditMode		as int,
							@intTrackChanges	as int
						)


As
Begin

/******************************************************************
Purpose	:	This Proc will run job-specific logic for HCALawson

Inputs	:	ClientID
			JobID
			TestMode
			AuditMode
			TrackChanges
		
Returns	:	None

Authors	:	Sean Macklin	19-Aug-2011

History	:	

Notes	:		

*******************************************************************/

Declare	@intError				int
Declare	@varMessage				varchar(255)
Declare	@varSPName				varchar(50)

Declare @varStoredProc			varchar(200)
Declare @varLogMsg				varchar(500)
Declare @vcRegValue				varchar(255)  
Declare @RunDate				DateTime
Declare @key					varchar(30)  
Declare @intArchiveLoadLogID	int

/*
	Declare	@intClientID		int
	Declare	@intJobID			int
	Declare	@intJobRunLogID		int
	Declare	@intTestMode		int
	Declare	@intAuditMode		int
	Declare	@intTrackChanges	int

	Set 	@intClientID		= 22036
	SET		@intJobID 			= 1642
	SET		@intJobRunLogID		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
*/


Set @varStoredProc	= 'sp_TCS_JobLogic_HCALawson'	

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
	Set @runDate = GetDate()
End
Else
Begin
	Set @runDate = Convert (DateTime, @vcRegValue)
End

Set @vcRegValue = NULL

Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar(8), @RunDate, 112)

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

Insert Into DataIOGeneric (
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
	Field3,
	Field4)
Select Distinct
	@intJobID,														-- mapJobID  
	@intJobRunLogID,												-- mapJobRunLogID  
	0,																-- mapDirectionFlag  
	@intSystemID,													-- mapSystemID  
	@intClientID,													-- mapClientID  
	'HD',															-- mapRecordType  
	NULL,															-- mapActionCode  
	NULL,															-- mapErrorCode  
	@key,															-- KeyField1  
	@key,															-- KeyField2  
	@key,															-- KeyField3
	'H',															-- RecordType
	'HCA',															-- HeaderId
	Replace (Convert (Char(10), @runDate, 101),'/',''),				-- HeaderDate
	Null															-- Filler
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

If @@ERROR != 0
	Begin
		Set @intError = 1    
		Goto ERRORHANDLER    
	End

Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   
	
/******************************************************************
 Create temp table for Protection/Leave Status
*******************************************************************/
Set @varLogMsg = 'Create temp table for Protection/Leave Status'	

Select 
	LPPS.EventID,
	SubString (Max (Right ('0000' + Cast (LPPS.PeriodID As VarChar(3)),4) + Case LPPS.ProtectionStatusDescription
		When 'Approved' Then '6'+LPPS.ProtectionStatusDescription
		When 'APPROVED-NON COUNT' Then '5Approved'
		When 'Pending' Then '4'+LPPS.ProtectionStatusDescription
		When 'Cancelled' Then '3'+LPPS.ProtectionStatusDescription
		When 'Denied' Then '2'+LPPS.ProtectionStatusDescription
		When 'Cancelled-Error' Then '1Cancelled'
		Else '4Pending'
	End),6,25) As LeaveStatus,
	Null As ProtectionTypeId,
	Replicate(' ',20) As ProtectionStatusReason,
	Max(LPPS.UpdateDate) as MaxUpdateDate,
	Replicate(' ',20) as Protection
Into #TmpLeaveStatus
From DataIOFMLLeaveProtectionStatus LPPS
Inner Join DataIOFMLLeave L
	On	L.mapJobId = LPPS.mapJobId
	And L.EventID	 = LPPS.EventID
	And L.PeriodID	 = LPPS.PeriodID
	And L.mapErrorCode Is Null
Where
		LPPS.mapJobID = @intJobID
Group By
	LPPS.EventID

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

CREATE NONCLUSTERED INDEX IDX_tmpLeave ON #TmpLeaveStatus 
	(EventID, LeaveStatus, ProtectionTypeId, ProtectionStatusReason, MaxUpdateDate, Protection)

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg	

If @@ERROR != 0 
Begin
	Set @intError = 1 
	Goto ERRORHANDLER 
End

/******************************************************************
 Temp Table Mapping - ProtectionTypeID and Protection
*******************************************************************/
Set @varLogMsg = 'Temp Table Mapping - ProtectionTypeID and Protection'	

Update t
Set ProtectionTypeID = LPPS.ProtectionTypeId,
	Protection = Ref.ShortDescription
From #TmpLeaveStatus t
	Inner Join DataIOFMLLeaveProtectionStatus LPPS
		On LPPS.EventID = t.EventID
	Inner Join DataIOFMLLeave L
		On	L.mapJobId = LPPS.mapJobId
		And L.EventID	 = LPPS.EventID
		And L.PeriodID	 = LPPS.PeriodID	
		And L.mapErrorCode Is Null	
	Inner Join DataIOFMLRefLeaveProtectionType Ref
		On Ref.mapJobID = LPPS.mapJobID
		And Ref.ProtectionTypeId = LPPS.ProtectionTypeId
Where LPPS.mapJobID = @intJobId
	And LPPS.ProtectionStatusDescription In ('APPROVED','APPROVED-NON COUNT','PENDING')
	And LPPS.ProtectionTypeId In (Select Distinct ProtectionTypeId
									From DataIOFMLRefLeaveProtectionType
									Where mapJobID = @intJobID
										And ShortDescription In
											(Select Distinct Protection 
											 From carHCAReasonCodes 
											 Where Protection Is Not Null))

Update t
Set Protection = NULL
From #TmpLeaveStatus t									
Where Protection = ''

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg	

If @@ERROR != 0 
Begin
	Set @intError = 1 
	Goto ERRORHANDLER 
End

/******************************************************************
 Temp Table Mapping - ProtectionStatusReason
*******************************************************************/
Set @varLogMsg = 'Temp Table Mapping - ProtectionStatusReason'	

Select Distinct LPPS.EventID Into #tmpIneligible
From DataIOFMLLeaveProtectionStatus LPPS
	Inner Join DataIOFMLLeave L
		On	L.mapJobId = LPPS.mapJobId
		And L.EventID	 = LPPS.EventID
		And L.PeriodID	 = LPPS.PeriodID
		And L.mapErrorCode Is Null
	Inner Join DataIOFMLRefProtectionStatusReason Ref2
		On Ref2.mapJobID = LPPS.mapJobID
		And Ref2.ID = LPPS.ProtectionStatusReasonID	
	Inner Join (Select EventID
				From (	Select LPPS.EventID, ProtectionStatusDescription, ProtectionStatusReasonID
						From DataIOFMLLeaveProtectionStatus LPPS
							Inner Join DataIOFMLLeave L
								On	L.mapJobId = LPPS.mapJobId
								And L.EventID	 = LPPS.EventID
								And L.PeriodID	 = LPPS.PeriodID
								And L.mapErrorCode Is Null
						and LPPS.mapJobID = @intJobId
						Group By LPPS.EventID, ProtectionStatusDescription, ProtectionStatusReasonID) a  		
				Group By EventID
				Having Count(*) = 1) b
		on b.EventId = LPPS.EventID
Where LPPS.mapJobId = @intJobId
	And Ref2.ShortDescription = 'INELIGIBLE' 
	and LPPS.ProtectionStatusDescription = 'DENIED'

Update t
Set ProtectionStatusReason = 'INELIGIBLE'
From #TmpLeaveStatus t
	Inner Join #tmpIneligible Elg
		On t.EventID = Elg.EventId

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

Drop Table #tmpIneligible

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg	

If @@ERROR != 0 
Begin
	Set @intError = 1 
	Goto ERRORHANDLER 
End

/******************************************************************
 Detail Record Mapping
*******************************************************************/
Set @varLogMsg = 'Detail Record Mapping'	

Insert Into DataIOGeneric (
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
	Field3,
	Field4,
	Field5,
	Field6,
	Field7,
	Field8,
	Field9,
	Field10,
	Field11,
	Field12,
	Field13
,Field16
,Field17
,Field18
,Field19
,Field20
,Field22)
Select Distinct
	@intJobID,																	-- mapJobID
	@intJobRunLogID,															-- mapJobRunLogID
	0,																			-- mapDirectionFlag
	@intSystemID,																-- mapSystemID
	@intClientID,																-- mapClientID
	'DT',																		-- mapRecordType
	NULL,																		-- mapActionCode
	NULL,																		-- mapErrorCode
	Emp.mapClientId,															-- KeyField1
	Ev.EventId,																	-- KeyField2
	Ev.EmployeePartyID,															-- KeyField3
	dw.EmployeeIdentifier,														-- Employee
	Emp.TaxPayerID,																-- SSN
	Right ('0000000000' + LTrim(RTrim(IsNull(Rg.ShortName,''))),10),			-- Location
	Null,																		-- LOAStartDate
	Null,																		-- ActionCode
	(Select Top 1 RC.LeaveReasonCode
	 From carHCAReasonCodes RC
	 Where		RC.PeriodStatus = TLS.LeaveStatus
			And RC.ReasonForLeaveID = Ev.ReasonForLeaveID
			And (   (RC.Paid = 'Y' And CHARINDEX ('Paid',CL.LongDescription) > 0)
				 or (RC.Paid = 'N' And CHARINDEX ('Paid',CL.LongDescription) = 0)
				 or  RC.Paid Is Null)
			And (   (RC.Corporate = 'Y' And CHARINDEX ('Corporate',CL.LongDescription) > 0)
				 or (RC.Corporate = 'N' And CHARINDEX ('Corporate',CL.LongDescription) = 0)
				 or  RC.Corporate Is Null)
			And (   (RC.Other= 'Y' And CHARINDEX ('Other',CL.LongDescription) > 0)
				 or (RC.Other = 'N' And CHARINDEX ('Other',CL.LongDescription) = 0)
				 or  RC.Other Is Null)
			And (   (RC.FMLA = 'Y' And CHARINDEX ('FMLA',CL.LongDescription) > 0)
				 or (RC.FMLA = 'N' And CHARINDEX ('FMLA',CL.LongDescription) = 0)
				 or  RC.FMLA Is Null)
			And (   (RC.Military= 'Y' And CHARINDEX ('Military',CL.LongDescription) > 0)
				 or (RC.Military = 'N' And CHARINDEX ('Military',CL.LongDescription) = 0)
				 or  RC.Military Is Null)
			And (   (RC.State = 'Y' And CHARINDEX ('State',CL.LongDescription) > 0)
				 or (RC.State = 'N' And CHARINDEX ('State',CL.LongDescription) = 0)
				 or  RC.State Is Null)
			And (   (RC.WC = 'Y' And CHARINDEX ('WC',CL.LongDescription) > 0)
				 or (RC.WC = 'N' And CHARINDEX ('WC',CL.LongDescription) = 0)
				 or  RC.WC Is Null)
			And (   RC.Protection Is Null And TLS.Protection Is Null )
	 Order By
			  Case When RC.Paid Is Null Then 0 Else 1 End
			+ Case When Corporate Is Null Then 0 Else 1 End
			+ Case When Other Is Null Then 0 Else 1 End
			+ Case When FMLA Is Null Then 0 Else 1 End
			+ Case When Military Is Null Then 0 Else 1 End
			+ Case When State Is Null Then 0 Else 1 End
			+ Case When WC Is Null Then 0 Else 1 End Desc),						-- ReasonCode
	Null,																		-- ExpectedReturnToWorkDate
	Null,																		-- ActualReturnToWorkDate
	Null,																		-- Comments
	Null,																		-- ChangeEffectiveDate
	Left (dw.LocationCode,4),													-- Company
	Null,																		-- Filler
	Ev.RTWDateTypeCode															-- Store RTWDateTypeCode for creation of Confirmed records.
 ,@runDate
,(Select RL.ShortDescription From FMLRefReasonForLeave RL Where RL.mapJobID = 1642 And RL.mapFileLoadLogId = 44704 And RL.ID = Ev.ReasonForLeaveID)
,CL.LongDescription
,TLS.ProtectionTypeID
,TLS.LeaveStatus
,L.PeriodID
From DataIOFMLEvent Ev
Inner Join DataIOFMLEmployee Emp
	On	Ev.mapJobID = Emp.mapJobID
	And Ev.EmployeePartyID = Emp.PartyId
Inner Join DataIOFMLPolicyHolderReportGroup Rg
	On	Rg.mapJobID = Emp.mapJobID
	And Rg.ReportGroupID = Emp.ReportGroupID
Inner Join DataIOFMLLeave L
	On	L.mapJobId = Ev.mapJobId
	And L.EventID	 = Ev.EventID
	And L.mapErrorCode Is Null
Inner Join #TmpLeaveStatus TLS
	On 	TLS.EventID = Ev.EventID
Left Outer Join DataIOFMLRefLeaveClassification CL
	On	CL.mapJobId = Ev.mapJobId
	And CL.ClassificationID = L.ClassificationID
Left Outer Join dwMapRecord8 dw
	On	dw.mapJobID = Ev.mapJobID
	And dw.mapDirectionFlag = Ev.mapDirectionFlag
	And dw.TaxpayerIdentifier = Emp.TaxPayerID
Where Ev.mapJobID = @intJobID
	And L.CancelledIndicatorCode = 'N'
	And Ev.OpenLeaveIndicatorCode	In ('C','O')
	And IsNull(Ev.ClosedReasonCode,'') <> 'ERROR'
	And Not (TLS.LeaveStatus = 'DENIED' And ProtectionStatusReason = 'INELIGIBLE')

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg	

If @@ERROR != 0 
Begin
	Set @intError = 1 
	Goto ERRORHANDLER 
End

/******************************************************************
 Update Reason Codes with Protection Criteria
*******************************************************************/
Set @varLogMsg = 'Update Reason Codes with Protection Criteria'

Update D
Set Field6 =
	(Select Top 1 RC.LeaveReasonCode
		 From carHCAReasonCodes RC
		 Where		RC.PeriodStatus = TLS.LeaveStatus
				And RC.ReasonForLeaveID = Ev.ReasonForLeaveID
				And (   (RC.Paid = 'Y' And CHARINDEX ('Paid',CL.LongDescription) > 0)
					 or (RC.Paid = 'N' And CHARINDEX ('Paid',CL.LongDescription) = 0)
					 or  RC.Paid Is Null)
				And (   (RC.Corporate = 'Y' And CHARINDEX ('Corporate',CL.LongDescription) > 0)
					 or (RC.Corporate = 'N' And CHARINDEX ('Corporate',CL.LongDescription) = 0)
					 or  RC.Corporate Is Null)
				And (   (RC.Other= 'Y' And CHARINDEX ('Other',CL.LongDescription) > 0)
					 or (RC.Other = 'N' And CHARINDEX ('Other',CL.LongDescription) = 0)
					 or  RC.Other Is Null)
				And (   (RC.FMLA = 'Y' And CHARINDEX ('FMLA',CL.LongDescription) > 0)
					 or (RC.FMLA = 'N' And CHARINDEX ('FMLA',CL.LongDescription) = 0)
					 or  RC.FMLA Is Null)
				And (   (RC.Military= 'Y' And CHARINDEX ('Military',CL.LongDescription) > 0)
					 or (RC.Military = 'N' And CHARINDEX ('Military',CL.LongDescription) = 0)
					 or  RC.Military Is Null)
				And (   (RC.State = 'Y' And CHARINDEX ('State',CL.LongDescription) > 0)
					 or (RC.State = 'N' And CHARINDEX ('State',CL.LongDescription) = 0)
					 or  RC.State Is Null)
				And (   (RC.WC = 'Y' And CHARINDEX ('WC',CL.LongDescription) > 0)
					 or (RC.WC = 'N' And CHARINDEX ('WC',CL.LongDescription) = 0)
					 or  RC.WC Is Null)
				And (   RC.Protection = Convert(Varchar, TLS.Protection) )
		 Order By
				  Case When RC.Paid Is Null Then 0 Else 1 End
				+ Case When Corporate Is Null Then 0 Else 1 End
				+ Case When Other Is Null Then 0 Else 1 End
				+ Case When FMLA Is Null Then 0 Else 1 End
				+ Case When Military Is Null Then 0 Else 1 End
				+ Case When State Is Null Then 0 Else 1 End
				+ Case When WC Is Null Then 0 Else 1 End Desc)
From DataIOGeneric D
	Inner Join #TmpLeaveStatus TLS
		On 	D.KeyField2 = TLS.EventID
		And D.mapJobID = @intJobID
	Inner Join DataIOFMLEvent Ev
		On D.mapJobID = Ev.mapJobID
		And D.KeyField2 = Ev.EventID
	Inner Join DataIOFMLLeave L
		On D.mapJobID = L.mapJobID
		And D.KeyField2 = L.EventID
		And L.mapErrorCode Is Null
	Left Outer Join DataIOFMLRefLeaveClassification CL
		On CL.mapJobID = L.mapJobID
		And CL.ClassificationID = L.ClassificationID	
Where D.mapJobID = @intJobID
	And D.mapRecordType = 'DT'
	And D.Field6 Is Null
	And TLS.ProtectionTypeId Is Not Null

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg	

If @@ERROR != 0 
Begin
	Set @intError = 1 
	Goto ERRORHANDLER 
End

/******************************************************************
 Store Reason Code for comparison
*******************************************************************/
Set @varLogMsg = 'Store Reason Code for comparison'

Update DataIOGeneric 
Set Field21 = Field6
Where mapJobID = @intJobID
	And mapRecordType = 'DT'

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg	

If @@ERROR != 0 
Begin
	Set @intError = 1 
	Goto ERRORHANDLER 
End

/******************************************************************
 Detail Mapping - 1 - New Records
*******************************************************************/
Set @varLogMsg = 'Detail Mapping - 1 - New Record'

Update DataIOGeneric
	Set	Field4 = Replace (Convert (Char(10), Cast (L.BeginDate As DateTime), 101),'/',''),											-- LOAStartDate
		Field5 = '1LOASTART',																										-- ActionCode
		Field7 = Replace (Convert (Char(10), IsNull (Cast (Ev.RTWDate As DateTime),DateAdd (Day,30,Cast (L.BeginDate As DateTime))), 101),'/',''),	-- ExpectedReturnToWorkDate
		Field8 = Null,																												-- ActualReturnToWorkDate
		Field10 = Replace (Convert (Char(10),Cast (L.BeginDate As DateTime), 101),'/','')											-- ChangeEffectiveDate
,Field15 = @varLogMsg
,Field22 = L.PeriodID
From DataIOGeneric D
Inner Join DataIOFMLEvent Ev
	On	Ev.mapJobID = D.mapJobID
	And Ev.EventID = D.KeyField2
Inner Join DataIOFMLLeave L
	On	L.mapJobID = D.mapJobID
	And L.EventID = D.KeyField2
	And L.mapErrorCode Is Null
Inner Join #TmpLeaveStatus TLS
	On 	TLS.EventID = Ev.EventID
Where	D.mapJobID = @intJobID
	And D.mapRecordType = 'DT'
	And D.Field5 Is Null
	And D.Field6 Is Not Null
	And Convert (Char(8),@RunDate,112) >= Convert (Char(8),Cast (L.BeginDate As DateTime), 112)
	And TLS.LeaveStatus In ('Approved','Pending')
	And Ev.ReasonForLeaveID <> 33
	And Not Exists (Select * From ArchiveDataIOGenericHistory AD
					Where AD.KeyField1 = D.KeyField1
					And AD.KeyField2 = D.KeyField2
					And AD.mapJobID = D.mapJobID
					And AD.mapErrorCode Is Null)

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg	

If @@ERROR != 0 
Begin
	Set @intError = 1 
	Goto ERRORHANDLER 
End

/******************************************************************
 Detail Mapping - 2 - New Records Bonding
*******************************************************************/
Set @varLogMsg = 'Detail Mapping - 2 - New Record Bonding'

Update DataIOGeneric
	Set	Field4 = Case
					When DateDiff(dd, L2.EndDate, L.BeginDate) > 1 Then 
						Replace (Convert (Char(10), Cast (L.BeginDate As DateTime), 101),'/','')
				End,																												-- LOAStartDate
/*
		Field5 = 	Case
					When Cast (Left (D.Field10,2) + '/' + SubString (D.Field10,3,2) + '/' + Right (D.Field10,4) As DateTime) <= Cast (IsNull (Left (AD2.Field8,2) + '/' + SubString (AD2.Field8,3,2) + '/' + Right (AD2.Field8,4),Left (AD2.Field7,2) + '/' + SubString (AD2.Field7,3,2) + '/' + Right (AD2.Field7,4)) As DateTime) Then '1LOACHANGE'
					Else '1LOASTART'
				End,																													-- ActionCode
*/
		Field5 = Case
					When DateDiff(dd, L2.EndDate, L.BeginDate) > 1 Then '1LOASTART'
					Else '1LOACHANGE'
				End,																													-- ActionCode

		Field7 = Case When IsNull (AD2.Field7,'') <> Replace (Convert (Char(10), IsNull (Cast (Ev.RTWDate As DateTime),DateAdd (Day,30,Cast (L.BeginDate As DateTime))), 101),'/','')
					Then Replace (Convert (Char(10), IsNull (Cast (Ev.RTWDate As DateTime),DateAdd (Day,30,Cast (L.BeginDate As DateTime))), 101),'/','')
					Else Null
				 End,																												-- ExpectedReturnToWorkDate
		Field8 = Null,																												-- ActualReturnToWorkDate
		Field10 = Replace (Convert (Char(10),Cast (L.BeginDate As DateTime), 101),'/','')											-- ChangeEffectiveDate
,Field15 = @varLogMsg
,Field22 = L.PeriodID
From DataIOGeneric D
Inner Join DataIOFMLEvent Ev
	On	Ev.mapJobID = D.mapJobID
	And Ev.EventID = D.KeyField2
Inner Join DataIOFMLLeave L
	On	L.mapJobID = D.mapJobID
	And L.EventID = D.KeyField2
	And L.mapErrorCode Is Null
Inner Join #TmpLeaveStatus TLS
	On 	TLS.EventID = Ev.EventID
Left Outer Join ArchiveDataIOGenericHistory AD2
	On	AD2.KeyField1 = D.KeyField1
	And AD2.Field2 = D.Field2
	And AD2.mapJobID = D.mapJobID
	And AD2.mapActionCode Is Not Null
	And AD2.mapErrorCode Is Null
	And AD2.mapRecordID = (Select MAX (AD4.mapRecordID) 
							From ArchiveDataIOGenericHistory AD4
							Where	AD4.KeyField1 = AD2.KeyField1
								And AD4.Field2 = AD2.Field2
								And AD4.mapJobID = AD2.mapJobID
								And AD4.mapActionCode Is Not Null
								And AD4.mapErrorCode Is Null
								And (	AD4.Field7 Is Not Null
									 or AD4.Field8 Is Not Null)
								And AD4.mapJobRunLogID <= @intArchiveLoadLogID
								And Cast (Left (AD4.Field10,2) + '/' + SubString (AD4.Field10,3,2) + '/' + Right (AD4.Field10,4) As DateTime) = 
													(Select MAX (Cast (Left (AD5.Field10,2) + '/' + SubString (AD5.Field10,3,2) + '/' + Right (AD5.Field10,4) As DateTime))
													From ArchiveDataIOGenericHistory AD5
													Where	AD5.KeyField1 = AD4.KeyField1
														And AD5.Field2 = AD4.Field2
														And AD5.mapJobID = AD4.mapJobID
														And AD5.mapActionCode Is Not Null
														And AD5.mapErrorCode Is Null
														And (	AD4.Field7 Is Not Null
															 or AD4.Field8 Is Not Null)))
Left Outer Join DataIOFMLLeave L2
	On	L2.mapJobID = D.mapJobID
	And L2.EventID = AD2.KeyField2
	And L2.mapErrorCode Is Null
Where	D.mapJobID = @intJobID
	And D.mapRecordType = 'DT'
	And D.Field5 Is Null
	And D.Field6 Is Not Null
	And Convert (Char(8),@RunDate,112) >= Convert (Char(8),Cast (L.BeginDate As DateTime), 112)
	And TLS.LeaveStatus In ('Approved','Pending')
	And Ev.ReasonForLeaveID = 33
	And Not Exists (Select * From ArchiveDataIOGenericHistory AD
					Where AD.KeyField1 = D.KeyField1
					And AD.KeyField2 = D.KeyField2
					And AD.mapJobID = D.mapJobID
					And AD.mapErrorCode Is Null)

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg	

If @@ERROR != 0 
Begin
	Set @intError = 1 
	Goto ERRORHANDLER 
End

/******************************************************************
 Detail Mapping - 3 - New Record - Reinstate previously denied
*******************************************************************/
Set @varLogMsg = 'Detail Mapping - 3 - New Record - Reinstate previously denied'

Update DataIOGeneric
	Set	Field4 = Replace (Convert (Char(10), Cast (L.BeginDate As DateTime), 101),'/',''),															-- LOAStartDate
		Field5 = '1LOASTART',																														-- ActionCode
		Field7 = Replace (Convert (Char(10), IsNull (Cast (Ev.RTWDate As DateTime),DateAdd (Day,30,Cast (L.BeginDate As DateTime))), 101),'/',''),	-- ExpectedReturnToWorkDate
		Field8 = Null,																																-- ActualReturnToWorkDate
		Field10 = Replace (Convert (Char(10),Cast (L.BeginDate As DateTime), 101),'/','')															-- ChangeEffectiveDate
,Field15 = @varLogMsg
,Field22 = L.PeriodID
From DataIOGeneric D
Inner Join DataIOFMLEvent Ev
	On	Ev.mapJobID = D.mapJobID
	And Ev.EventID = D.KeyField2
Inner Join ArchiveDataIOGenericHistory AD
	On	AD.KeyField1 = D.KeyField1
	And AD.KeyField2 = D.KeyField2
	And AD.mapJobID = D.mapJobID
	And AD.mapArchiveIsCurrent = 1
Inner Join DataIOFMLLeave L
	On	L.mapJobID = D.mapJobID
	And L.EventID = D.KeyField2
	And L.mapErrorCode Is Null
Inner Join #TmpLeaveStatus TLS
	On 	TLS.EventID = Ev.EventID
Where	D.mapJobID = @intJobID
	And D.mapRecordType = 'DT'
	And D.Field5 Is Null
	And D.Field6 Is Not Null
	And Convert (Char(8),@RunDate,112) >= Convert (Char(8),Cast (L.BeginDate As DateTime), 112)
	And TLS.LeaveStatus In ('Approved','Pending')
	And AD.Field5 = '1LOARETURN'
	And AD.Field6 = 'LOA-DENIED'
	And IsNull(AD.Field21,'') <> D.Field6
						
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg	

If @@ERROR != 0 
Begin
	Set @intError = 1 
	Goto ERRORHANDLER 
End

/******************************************************************
 Detail Mapping - 4 - New Record - Leave Start Date Change Start Record
*******************************************************************/
Set @varLogMsg = 'Detail Mapping - 4 - New Record - Leave Start Date Change Start Record'

Update DataIOGeneric
	Set	Field4 = Replace (Convert (Char(10), Cast (L.BeginDate As DateTime), 101),'/',''),											-- LOAStartDate
		Field5 = '1LOASTART',																										-- ActionCode
		Field7 = Replace (Convert (Char(10), IsNull (Cast (Ev.RTWDate As DateTime),DateAdd (Day,30,Cast (L.BeginDate As DateTime))), 101),'/',''),	-- ExpectedReturnToWorkDate
		Field8 = Null,																												-- ActualReturnToWorkDate
		Field10 = Replace (Convert (Char(10),Cast (L.BeginDate As DateTime), 101),'/','')											-- ChangeEffectiveDate
,Field15 = @varLogMsg
,Field22 = L.PeriodID
From DataIOGeneric D
Inner Join DataIOFMLEvent Ev
	On	Ev.mapJobID = D.mapJobID
	And Ev.EventID = D.KeyField2
Inner Join ArchiveDataIOGenericHistory AD
	On	AD.KeyField1 = D.KeyField1
	And AD.KeyField2 = D.KeyField2
	And AD.mapJobID = D.mapJobID
	And AD.mapArchiveIsCurrent = 1
	And AD.Field5 = '1LOARETURN'
	And AD.Field6 = 'LOA-CANCEL'
	And AD.Field14 = 'Start Date Change'
Inner Join DataIOFMLLeave L
	On	L.mapJobID = D.mapJobID
	And L.mapJobRunLogID = D.mapJobRunLogID	
	And L.EventID = D.KeyField2
	And L.PeriodID = IsNull(AD.Field22, 1)
Inner Join #TmpLeaveStatus TLS
	On 	TLS.EventID = Ev.EventID
Where	D.mapJobID = @intJobID
	And D.mapRecordType = 'DT'
	And D.Field6 Is Not Null
	And TLS.LeaveStatus In ('Approved','Pending')
	
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg	

If @@ERROR != 0 
Begin
	Set @intError = 1 
	Goto ERRORHANDLER 
End


/******************************************************************
 Detail Mapping - 5 - Return Record - RTW Date Confirmed
*******************************************************************/
Set @varLogMsg = 'Detail Mapping - 5 - Return Record - RTW Date Confirmed'

Update DataIOGeneric
	Set	Field4 = Null,																				-- LOAStartDate
		Field5 = '1LOARETURN',																		-- ActionCode
		Field6 = 'LOA-RETURN',																		-- ReasonCode
		Field7 = Null,																				-- ExpectedReturnToWorkDate
		Field8 = Replace (Convert (Char(10), Cast (Ev.RTWDate As DateTime), 101),'/',''),			-- ActualReturnToWorkDate
		Field10 = Replace (Convert (Char(10),Cast (Ev.RTWDate As DateTime), 101),'/','')			-- ChangeEffectiveDate
,Field15 = @varLogMsg
,Field22 = L.PeriodID
From DataIOGeneric D
Inner Join ArchiveDataIOGenericHistory AD
	On	AD.KeyField1 = D.KeyField1
	And AD.KeyField2 = D.KeyField2
	And AD.mapJobID = D.mapJobID
	And AD.mapArchiveIsCurrent = 1
Inner Join DataIOFMLEvent Ev
	On	Ev.mapJobID = D.mapJobID
	And Ev.EventID = D.KeyField2
Inner Join DataIOFMLLeave L
	On	L.mapJobID = D.mapJobID
	And L.EventID = D.KeyField2
	And L.mapErrorCode Is Null
Inner Join #TmpLeaveStatus TLS
	On 	TLS.EventID = Ev.EventID
Where	D.mapJobID = @intJobID
	And D.mapRecordType = 'DT'
	And D.Field5 Is Null	
	And @RunDate >= DateAdd(d, -3, Ev.RTWDate)
	And TLS.LeaveStatus In ('Approved','Pending')
	And D.Field13 = 'C'
	And IsNull(AD.Field13,'') <> 'C'
															
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg	

If @@ERROR != 0 
Begin
	Set @intError = 1 
	Goto ERRORHANDLER 
End

/******************************************************************
 Detail Mapping - 6 - Return Record - Denied
*******************************************************************/
Set @varLogMsg = 'Detail Mapping - 6 - Return Record - Denied'

Update DataIOGeneric
	Set	Field4 = Null,																							-- LOAStartDate
		Field5 = '1LOARETURN',																					-- ActionCode
		Field6 = 'LOA-DENIED',																					-- ReasonCode
		Field7 = Null,																							-- ExpectedReturnToWorkDate
		Field8 = Replace (Convert (Char(10),Cast (L.BeginDate As DateTime), 101),'/',''),						-- ActualReturnToWorkDate
		Field10 = Replace (Convert (Char(10),Cast (L.BeginDate As DateTime), 101),'/','')						-- ChangeEffectiveDate
,Field15 = @varLogMsg
,Field22 = L.PeriodID
From DataIOGeneric D
Inner Join ArchiveDataIOGenericHistory AD
	On	AD.KeyField1 = D.KeyField1
	And AD.KeyField2 = D.KeyField2
	And AD.mapJobID = D.mapJobID
	And AD.mapArchiveIsCurrent = 1
Inner Join DataIOFMLEvent Ev
	On	Ev.mapJobID = D.mapJobID
	And Ev.EventID = D.KeyField2
Inner Join DataIOFMLLeave L
	On	L.mapJobID = D.mapJobID
	And L.EventID = D.KeyField2
	And L.mapErrorCode Is Null
Inner Join #TmpLeaveStatus TLS
	On 	TLS.EventID = Ev.EventID
Where	D.mapJobID = @intJobID
	And D.mapRecordType = 'DT'
	And D.Field5 Is Null
	And TLS.LeaveStatus = 'Denied'
	
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg	

If @@ERROR != 0 
Begin
	Set @intError = 1 
	Goto ERRORHANDLER 
End

/******************************************************************
 Detail Mapping - 7 - Return Record - Leave Start Date Change Cancel Record
*******************************************************************/
Set @varLogMsg = 'Detail Mapping - 7 - Return Record - Leave Start Date Change Cancel Record'

Update DataIOGeneric
	Set	Field4 = Null,																							-- LOAStartDate
		Field5 = '1LOARETURN',																					-- ActionCode
		Field6 = 'LOA-CANCEL',																					-- ReasonCode
		Field7 = Null,																							-- ExpectedReturnToWorkDate
		Field8 = AD.Field4,																						-- ActualReturnToWorkDate
		Field10 = AD.Field4,																					-- ChangeEffectiveDate
		Field14 = 'Start Date Change'																			-- Record Cancel to create new record on next run.
,Field15 = @varLogMsg
,Field22 = L.PeriodID
From DataIOGeneric D
Inner Join ArchiveDataIOGenericHistory AD
	On	AD.KeyField1 = D.KeyField1
	And AD.KeyField2 = D.KeyField2
	And AD.mapJobID = D.mapJobID
	And AD.Field5 = '1LOASTART'
	And AD.mapRecordID = (Select MAX (Ad2.mapRecordID) 
							From ArchiveDataIOGenericHistory AD2
							Where	AD2.KeyField1 = AD.KeyField1
								And AD2.KeyField2 = AD.KeyField2
								And AD2.mapJobID = AD.mapJobID
								And AD2.mapJobRunLogID <= @intArchiveLoadLogID
								And AD2.Field5 = '1LOASTART')
Inner Join DataIOFMLEvent Ev
	On	Ev.mapJobID = D.mapJobID
	And Ev.EventID = D.KeyField2
Inner Join DataIOFMLLeave L
	On	L.mapJobID = D.mapJobID
	And L.mapJobRunLogID = D.mapJobRunLogID	
	And L.EventID = D.KeyField2
	And L.PeriodID = IsNull(AD.Field22, 1)
Where	D.mapJobID = @intJobID
	And D.mapRecordType = 'DT'
	And D.Field5 Is Null
	And AD.Field4 <> Replace (Convert (Char(10),Cast (L.BeginDate As DateTime), 101),'/','')
	And IsNull(AD.Field14,'') <> 'Start Date Change'
	
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg	

If @@ERROR != 0 
Begin
	Set @intError = 1 
	Goto ERRORHANDLER 
End

/******************************************************************
 Detail Mapping - 8 - Return Record - Cancelled Records
*******************************************************************/
Set @varLogMsg = 'Detail Mapping - 8 - Return Record - Cancelled Record'

Update DataIOGeneric
	Set	Field4 = Null,																							-- LOAStartDate
		Field5 = '1LOARETURN',																					-- ActionCode
		Field6 = 'LOA-CANCEL',																					-- ReasonCode
		Field7 = Null,																							-- ExpectedReturnToWorkDate
		Field8 = AD.Field4,																						-- ActualReturnToWorkDate
		Field10 = AD.Field4																						-- ChangeEffectiveDate
,Field15 = @varLogMsg
,Field22 = L.PeriodID
From DataIOGeneric D
Inner Join ArchiveDataIOGenericHistory AD
	On	AD.KeyField1 = D.KeyField1
	And AD.KeyField2 = D.KeyField2
	And AD.mapJobID = D.mapJobID
	And AD.mapActionCode Is Not Null
	And AD.mapErrorCode Is Null
	And AD.Field5 = '1LOASTART'
	And AD.mapRecordID = (Select MAX (Ad2.mapRecordID) 
							From ArchiveDataIOGenericHistory AD2
							Where	AD2.KeyField1 = AD.KeyField1
								And AD2.KeyField2 = AD.KeyField2
								And AD2.mapJobID = AD.mapJobID
								And AD2.mapActionCode Is Not Null
								And AD2.mapErrorCode Is Null
								And AD.mapJobRunLogID <= @intArchiveLoadLogID
								And AD2.Field5 = '1LOASTART')
Inner Join DataIOFMLEvent Ev
	On	Ev.mapJobID = D.mapJobID
	And Ev.EventID = D.KeyField2
Inner Join DataIOFMLLeave L
	On	L.mapJobID = D.mapJobID
	And L.EventID = D.KeyField2
	And L.mapErrorCode Is Null
Inner Join #TmpLeaveStatus TLS
	On 	TLS.EventID = Ev.EventID
Where	D.mapJobID = @intJobID
	And D.mapRecordType = 'DT'
	And D.Field5 Is Null
	And TLS.LeaveStatus In ('Cancelled')
	
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg	

If @@ERROR != 0 
Begin
	Set @intError = 1 
	Goto ERRORHANDLER 
End

/******************************************************************
 Detail Mapping - 9 - Change Record - Reason Code Changed
*******************************************************************/
Set @varLogMsg = 'Detail Mapping - 9 - Change Record - Reason Code Changed'

Update DataIOGeneric
	Set	Field4 = Null,																																-- LOAStartDate
		Field5 = '1LOACHANGE',																														-- ActionCode
		Field7 = Case When Ev.RTWDate Is Null Then Null
					  When AD2.Field7 <> Replace (Convert (Char(10),Cast (Ev.RTWDate As DateTime), 101),'/','') And D.Field13 <> 'C'
					  Then Replace (Convert (Char(10),Cast (Ev.RTWDate As DateTime), 101),'/','')
					Else Null
				 End,																																-- ExpectedReturnToWorkDate
		Field8 = Null,																																-- ActualReturnToWorkDate
		Field10 = Replace (Convert (Char(10),Cast (L.BeginDate As DateTime), 101),'/','')															-- ChangeEffectiveDate
,Field15 = @varLogMsg
,Field22 = L.PeriodID
From DataIOGeneric D
Inner Join ArchiveDataIOGenericHistory AD
	On	AD.KeyField1 = D.KeyField1
	And AD.KeyField2 = D.KeyField2
	And AD.mapJobID = D.mapJobID
	And AD.mapArchiveIsCurrent = 1
Left Outer Join ArchiveDataIOGenericHistory AD2
	On	AD2.KeyField1 = D.KeyField1
	And AD2.KeyField2 = D.KeyField2
	And AD2.mapJobID = D.mapJobID
	And AD2.mapRecordID = (Select Max(AD3.mapRecordID)
						  From ArchiveDataIOGenericHistory AD3
						  Where AD2.KeyField1 = AD3.KeyField1
							And AD2.KeyField2 = AD3.KeyField2
							And AD2.mapJobID = AD3.mapJobID
							And AD3.Field7 Is Not Null)	
Inner Join DataIOFMLEvent Ev
	On	Ev.mapJobID = D.mapJobID
	And Ev.EventID = D.KeyField2
Inner Join DataIOFMLLeave L
	On	L.mapJobID = D.mapJobID
	And L.EventID = D.KeyField2
	And L.mapErrorCode Is Null
Inner Join #TmpLeaveStatus TLS
	On 	TLS.EventID = Ev.EventID
Where	D.mapJobID = @intJobID
	And D.mapRecordType = 'DT'
	And D.Field5 Is Null
	And D.Field6 Is Not Null
	And Convert (Char(8),@RunDate,112) >= Convert (Char(8),Cast (L.BeginDate As DateTime), 112)
	And TLS.LeaveStatus In ('Approved','Pending')
	And IsNull(AD.Field21,'') <> D.Field6	
	
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg	

If @@ERROR != 0 
Begin
	Set @intError = 1 
	Goto ERRORHANDLER 
End

/******************************************************************
 Detail Mapping - 10 - Change Record - RTW Date Changed
*******************************************************************/
Set @varLogMsg = 'Detail Mapping - 10 - Change Record - RTW Date Changed'

Update DataIOGeneric
	Set	Field4 = Null,																																-- LOAStartDate
		Field5 = '1LOACHANGE',
		Field6 = null,																														-- ActionCode
		Field7 = Replace (Convert (Char(10), IsNull (Cast (Ev.RTWDate As DateTime),DateAdd (Day,30,Cast (L.BeginDate As DateTime))), 101),'/',''),	-- ExpectedReturnToWorkDate
		Field8 = Null,																																-- ActualReturnToWorkDate
		Field10 = Replace (Convert (Char(10),@RunDate, 101),'/','')																					-- ChangeEffectiveDate
,Field15 = @varLogMsg
,Field22 = L.PeriodID
From DataIOGeneric D
Inner Join ArchiveDataIOGenericHistory AD
	On	AD.KeyField1 = D.KeyField1
	And AD.KeyField2 = D.KeyField2
	And AD.mapJobID = D.mapJobID
	And AD.mapRecordID = (Select Max(mapRecordID)
						  From ArchiveDataIOGenericHistory AD2
						  Where AD.KeyField1 = AD2.KeyField1
							And AD.KeyField2 = AD2.KeyField2
							And AD.mapJobID = AD2.mapJobID
							And AD2.Field7 Is Not Null)								
Inner Join DataIOFMLEvent Ev
	On	Ev.mapJobID = D.mapJobID
	And Ev.EventID = D.KeyField2
Inner Join DataIOFMLLeave L
	On	L.mapJobID = D.mapJobID
	And L.EventID = D.KeyField2
	And L.mapErrorCode Is Null
Inner Join #TmpLeaveStatus TLS
	On 	TLS.EventID = Ev.EventID
Where	D.mapJobID = @intJobID
	And D.mapRecordType = 'DT'
	And D.Field5 Is Null
	And TLS.LeaveStatus In ('Approved','Pending')
	And AD.Field7 <> Replace (Convert (Char(10), IsNull (Cast (Ev.RTWDate As DateTime),DateAdd (Day,30,Cast (L.BeginDate As DateTime))), 101),'/','')
	And D.Field13 <> 'C'
	
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg	

If @@ERROR != 0 
Begin
	Set @intError = 1 
	Goto ERRORHANDLER 
End

/******************************************************************
  Detail Mapping - 11 - Exclude blank ActionCode Records
*******************************************************************/

Set @varLogMsg = 'Detail Mapping - 11 - Exclude blank ActionCode Records'

--Save into other table for troubleshooting
Insert Into DataIOGeneric_1 (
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
	Field3,
	Field4,
	Field5,
	Field6,
	Field7,
	Field8,
	Field9,
	Field10,
	Field11,
	Field12,
	Field13,
	Field14,
	Field15,
	Field16,
	Field17,
	Field18,
	Field19,
	Field20,
	Field21,
	Field22)
Select Distinct
	@intJobID,																	-- mapJobID
	@intJobRunLogID,															-- mapJobRunLogID
	0,																			-- mapDirectionFlag
	@intSystemID,																-- mapSystemID
	@intClientID,																-- mapClientID
	'DT',																		-- mapRecordType
	NULL,																		-- mapActionCode
	NULL,																		-- mapErrorCode
	KeyField1,
	KeyField2,
	KeyField3,
	Field1,
	Field2,
	Field3,
	Field4,
	Field5,
	Field6,
	Field7,
	Field8,
	Field9,
	Field10,
	Field11,
	Field12,
	Field13,
	Field14,
	Field15,
	Field16,
	Field17,
	Field18,
	Field19,
	Field20,
	Field21,
	Field22
From DataIOGeneric D
Where	D.mapJobID = @intJobID
	And D.mapRecordType = 'DT'
	And D.Field5 Is Null

Delete D
From DataIOGeneric D
Where	D.mapJobID = @intJobID
	And D.mapRecordType = 'DT'
	And D.Field5 Is Null
	
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg	

If @@ERROR != 0 
Begin
	Set @intError = 1 
	Goto ERRORHANDLER 
End

/******************************************************************
  Detail Mapping - 12 - Exclude Records With Invalid Change Effective Dates
*******************************************************************/

--Set @varLogMsg = 'Detail Mapping - 12 - Exclude Records With Invalid Change Effective Dates'
Set @varLogMsg = 'Detail Mapping - 12 - Copy Records With Invalid Change Effective Dates'

--Save into other table for troubleshooting
Insert Into DataIOGeneric_1 (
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
	Field3,
	Field4,
	Field5,
	Field6,
	Field7,
	Field8,
	Field9,
	Field10,
	Field11,
	Field12,
	Field13,
	Field14,
	Field15,
	Field16,
	Field17,
	Field18,
	Field19,
	Field20,
	Field21,
	Field22)
Select Distinct
	@intJobID,																	-- mapJobID
	@intJobRunLogID,															-- mapJobRunLogID
	0,																			-- mapDirectionFlag
	@intSystemID,																-- mapSystemID
	@intClientID,																-- mapClientID
	'DT',																		-- mapRecordType
	NULL,																		-- mapActionCode
	NULL,																		-- mapErrorCode
	D.KeyField1,
	D.KeyField2,
	D.KeyField3,
	D.Field1,
	D.Field2,
	D.Field3,
	D.Field4,
	D.Field5,
	D.Field6,
	D.Field7,
	D.Field8,
	D.Field9,
	D.Field10,
	D.Field11,
	D.Field12,
	D.Field13,
	D.Field14,
	D.Field15,
	D.Field16,
	D.Field17,
	D.Field18,
	D.Field19,
	D.Field20,
	D.Field21,
	D.Field22
From DataIOGeneric D
Inner Join ArchiveDataIOGenericHistory AD
	On	AD.KeyField1 = D.KeyField1
	And AD.KeyField2 = D.KeyField2
	And AD.mapJobID = D.mapJobID
	And AD.mapArchiveIsCurrent = 1
Where	D.mapJobID = @intJobID
	And D.mapRecordType = 'DT'
	And D.Field10 Is Not Null
	And AD.Field10 Is Not Null
	And (
			(Convert (DateTime, Left(D.Field10, 2) + '/' + SubString(D.Field10,3,2) + '/' + Right(D.Field10,4)) <
			Convert (DateTime, Left(AD.Field10, 2) + '/' + SubString(AD.Field10,3,2) + '/' + Right(AD.Field10,4)))
		--		OR
		--	(DateAdd(dd, -1, Convert (DateTime, Left(D.Field10, 2) + '/' + SubString(D.Field10,3,2) + '/' + Right(D.Field10,4))) =
		--	Convert (DateTime, Left(AD.Field10, 2) + '/' + SubString(AD.Field10,3,2) + '/' + Right(AD.Field10,4))
		--	  And D.Field5 = '1LOARETURN' And D.Field6 = 'LOA-DENIED' And AD.Field5 = '1LOARETURN' And AD.Field6 = 'LOA-RETURN')
		--		OR
		--	(Convert (DateTime, Left(D.Field10, 2) + '/' + SubString(D.Field10,3,2) + '/' + Right(D.Field10,4)) =
		--	Convert (DateTime, Left(AD.Field10, 2) + '/' + SubString(AD.Field10,3,2) + '/' + Right(AD.Field10,4))
		--	  And D.Field5 = '1LOARETURN' And D.Field6 = 'LOA-DENIED' And AD.Field5 = '1LOARETURN' And AD.Field6 = 'LOA-RETURN')
		)
/*
Delete D
From DataIOGeneric D
Inner Join ArchiveDataIOGenericHistory AD
	On	AD.KeyField1 = D.KeyField1
	And AD.KeyField2 = D.KeyField2
	And AD.mapJobID = D.mapJobID
	And AD.mapArchiveIsCurrent = 1
Where	D.mapJobID = @intJobID
	And D.mapRecordType = 'DT'
	And D.Field10 Is Not Null
	And AD.Field10 Is Not Null
	And (
			(Convert (DateTime, Left(D.Field10, 2) + '/' + SubString(D.Field10,3,2) + '/' + Right(D.Field10,4)) <
			Convert (DateTime, Left(AD.Field10, 2) + '/' + SubString(AD.Field10,3,2) + '/' + Right(AD.Field10,4)))
		--		OR
		--	(DateAdd(dd, -1, Convert (DateTime, Left(D.Field10, 2) + '/' + SubString(D.Field10,3,2) + '/' + Right(D.Field10,4))) =
		--	Convert (DateTime, Left(AD.Field10, 2) + '/' + SubString(AD.Field10,3,2) + '/' + Right(AD.Field10,4))
		--	  And D.Field5 = '1LOARETURN' And D.Field6 = 'LOA-DENIED' And AD.Field5 = '1LOARETURN' And AD.Field6 = 'LOA-RETURN')
		--		OR
		--	(Convert (DateTime, Left(D.Field10, 2) + '/' + SubString(D.Field10,3,2) + '/' + Right(D.Field10,4)) =
		--	Convert (DateTime, Left(AD.Field10, 2) + '/' + SubString(AD.Field10,3,2) + '/' + Right(AD.Field10,4))
		--	  And D.Field5 = '1LOARETURN' And D.Field6 = 'LOA-DENIED' And AD.Field5 = '1LOARETURN' And AD.Field6 = 'LOA-RETURN')
		)
				
*/	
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
  
Insert Into DataIOGeneric (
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
	Field3,
	Field4)
Select Distinct  
	@intJobID,														-- mapJobID  
	@intJobRunLogID,												-- mapJobRunLogID  
	0,																-- mapDirectionFlag  
	@intSystemID,													-- mapSystemID  
	@intClientID,													-- mapClientID  
	'TR',															-- mapRecordType  
	NULL,															-- mapActionCode  
	NULL,															-- mapErrorCode  
	@key,															-- KeyField1  
	@key,															-- KeyField2  
	@key,															-- KeyField3
	'T',															-- RecordType
	'HCA',															-- TrailerId
	Replace (Convert (Char(10), @runDate, 101),'/',''),				-- TrailerDate
	Null															-- Filler

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   

If @@ERROR != 0
	Begin
		Set @intError = 1    
		Goto ERRORHANDLER    
	End

Return

ErrorHandler:
	--Get the SP name
	Select	@varSPName = object_name(@@procid)

	-- Store the Error Message in the var
	Select @varMessage = 
		Case @intError
			When 1 Then 'Error: There was a problem with ' + @varLogMsg + '.'
			Else 'General Error at ' + Cast(@intError as varchar)
		End

	--This will Raise the Error with the SP Name :: Error Message Set Above
	Set	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	
	/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0
	
	
	RaisError(@varMessage, 16, 1)

	Return

End


go
dba.stagetodbo
go
