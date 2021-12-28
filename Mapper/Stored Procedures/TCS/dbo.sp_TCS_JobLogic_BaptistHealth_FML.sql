create procedure stage.sp_TCS_JobLogic_BaptistHealth_FML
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
Purpose	:	This Proc will run job-specific logic for Baptist Health FML

Inputs	:	ClientID
			JobID
			TestMode
			AuditMode
			TrackChanges
		
Returns	:	None

Authors	:	Sean Macklin	09-Nov-2012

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
declare @RestoreArchiveFromLoadLogID int

/*
	Declare	@intClientID		int
	Declare	@intJobID			int
	Declare	@intJobRunLogID		int
	Declare	@intTestMode		int
	Declare	@intAuditMode		int
	Declare	@intTrackChanges	int
	Declare @intSystemID			int

	Set 	@intClientID		= 22051
	SET		@intJobID 			= 2927
	SET		@intJobRunLogID		= -1
	SET		@intTestMode 		= 1
	SET		@intAuditMode		= 0
	SET		@intTrackChanges	= 0
	Set		@intSystemID		= 3
*/


Set @varStoredProc	= 'sp_TCS_JobLogic_BaptistHealth_FML'	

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

/******************************************************************
  Set Restore Archive From Load Log ID
*******************************************************************/	
Set @varLogMsg = 'Set Restore Archive From Load Log ID'	

Exec sp_mapGetDBRegValue @intClientID, 
						@intJobID, 
						'RestoreArchiveFromLoadLogID',
						@vcRegValue OUTPUT
							
If (@vcRegValue Is Null or isnumeric(@vcRegValue) = 0)
Begin
	Set @RestoreArchiveFromLoadLogID = -1
End
Else
Begin
	Set @RestoreArchiveFromLoadLogID = Convert (int, @vcRegValue)
End

Set @vcRegValue = NULL

Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar(8), @RestoreArchiveFromLoadLogID)

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

If @@ERROR != 0   
Begin  
	Set @intError = 1  
	Goto ERRORHANDLER  
End


/******************************************************************
 Create temp table #TmpAllLeaves for Protection/Leave Status
*******************************************************************/
Set @varLogMsg = 'Create temp table #TmpAllLeaves for Protection/Leave Status'	

Select Distinct
	L.EventId,
	L.PeriodId,
	Case
		When CL.FMLACoverageIndicatorCode = 'Y' Then 'FML'
		When	LPT.LongDescription = 'Baptist Work Permit Expiration Leave'
			And	CL.LongDescription = 'Corporate' Then 'WPENP'
		Else 'NFML'
	End As LeaveTypeClassification,
	convert(datetime,L.BeginDate) as BeginDate,
	convert(datetime,L.EndDate) as EndDate
Into #TmpAllLeaves
From DataIOFMLLeaveProtectionStatus LPPS
Inner Join DataIOFMLLeave L
	On	L.mapJobId = LPPS.mapJobId
	And L.EventID	 = LPPS.EventID
	And L.PeriodID = LPPS.PeriodID
	And L.mapErrorCode Is Null
Left Outer Join DataIOFMLRefLeaveClassification CL
	On	CL.mapJobId = LPPS.mapJobId
	And CL.ClassificationID = L.ClassificationID
Left Outer Join DataIOFMLRefLeaveProtectionType LPT                                          
	On	LPT.mapJobID = LPPS.mapJobId                                          
	And	LPT.ProtectionTypeID = LPPS.ProtectionTypeID                                     
Where LPPS.mapJobID = @intJobID
	And LPPS.ProtectionStatusDescription = 'Approved'
	And L.PeriodTypeCode <> 'INT'
	And L.PeriodTypeCode <> 'RED'

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

Set @varLogMsg = 'Create index on #TmpAllLeaves'	

create clustered index ix_TmpAllLeaves_EventIDPeriodIDBeginDateLeaveTypeClassification on #TmpAllLeaves (EventID, PeriodID, BeginDate, LeaveTypeClassification)

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

Set @varLogMsg = 'Create temp table #TmpCloseLeaves for Protection/Leave Status'	


Select Distinct
	T.EventId,
	T.PeriodId,
	T.LeaveTypeClassification,
	T.BeginDate,
	(Select Max (T2.EndDate) From #TmpAllLeaves T2 Where T2.EventID = T.EventId) As EndDate
Into #TmpCloseLeaves
From #TmpAllLeaves T
Where T.PeriodID = (Select Max (T2.PeriodId) From #TmpAllLeaves T2 Where T2.EventID = T.EventId)

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


/*
Delete T
From #TmpAllLeaves T
Where
	(Select Top 1 T2.PeriodId
	 From #TmpAllLeaves T2
	 Where T2.EventID = T.EventId
		And (   (    T2.PeriodID = (Select Max (T3.PeriodId) From #TmpAllLeaves T3 Where T3.EventID = T2.EventID And T3.PeriodID < T.PeriodID)
			     And T2.LeaveTypeClassification <> T.LeaveTypeClassification))
			 or T.PeriodID = (Select Min (T3.PeriodId) From #TmpAllLeaves T3 Where T3.EventID = T.EventID)) Is Null
*/

/* lsh 1/17/17 - QC #206831 - Added #ArchiveDataIOGenericFMLAHistory, #MinimumPeriodIDs and added a 
additional set of parenthesis around the last part of the delete from #TmpAllLeaves which had an
and vs or that was unclear what the precedence was.  
*/


--Set @varLogMsg = 'Create temp table #ArchiveDataIOGenericFMLAHistory'	


--CREATE TABLE #ArchiveDataIOGenericFMLAHistory(
--	[mapRecordID] [bigint] IDENTITY(1,1) NOT NULL,
--	[mapArchiveBeginDate] [smalldatetime] NULL,
--	[mapArchiveEndDate] [smalldatetime] NULL,
--	[mapJobID] [int] NOT NULL,
--	[mapJobRunLogID] [int] NOT NULL,
--	[mapDirectionFlag] [int] NOT NULL,
--	[mapSystemID] [int] NOT NULL,
--	[mapClientID] [int] NOT NULL,
--	[mapRecordType] [varchar](10) NULL,
--	[mapActionCode] [varchar](10) NULL,
--	[mapErrorCode] [int] NULL,
--	[mapArchiveBeginLogID] [int] NOT NULL,
--	[mapArchiveEndLogID] [int] NOT NULL,
--	[mapArchiveDeleteLogID] [int] NULL,
--	[mapArchiveIsCurrent] [bit] NOT NULL,
--	[mapArchiveIsDeleted] [bit] NOT NULL,
--	[KeyField1] [varchar](255) NOT NULL,
--	[KeyField2] [varchar](255) NOT NULL,
--	[KeyField3] [varchar](255) NOT NULL,
--	[Field1] [varchar](255) NULL,
--	[Field2] [varchar](255) NULL,
--	[Field3] [varchar](255) NULL,
--	[Field4] [varchar](255) NULL,
--	[Field5] [varchar](255) NULL,
--	[Field6] [varchar](255) NULL,
--	[Field7] [varchar](255) NULL,
--	[Field8] [varchar](255) NULL,
--	[Field9] [varchar](255) NULL,
--	[Field10] [varchar](255) NULL,
--	[Field11] [varchar](255) NULL,
--	[Field12] [varchar](255) NULL,
--	[Field13] [varchar](255) NULL,
--	[Field14] [varchar](255) NULL,
--	[Field15] [varchar](255) NULL,
--	[Field16] [varchar](255) NULL,
--	[Field17] [varchar](255) NULL,
--	[Field18] [varchar](255) NULL,
--	[Field19] [varchar](255) NULL,
--	[Field20] [varchar](255) NULL,
--	[Field21] [varchar](255) NULL,
--	[Field22] [varchar](255) NULL,
--	[Field23] [varchar](255) NULL,
--	[Field24] [varchar](255) NULL,
--	[Field25] [varchar](255) NULL,
--	[Field26] [varchar](255) NULL,
--	[Field27] [varchar](255) NULL,
--	[Field28] [varchar](255) NULL,
--	[Field29] [varchar](255) NULL,
--	[Field30] [varchar](255) NULL,
--	[Field31] [varchar](255) NULL,
--	[Field32] [varchar](255) NULL,
--	[Field33] [varchar](255) NULL,
--	[Field34] [varchar](255) NULL,
--	[Field35] [varchar](255) NULL,
--	[Field36] [varchar](255) NULL,
--	[Field37] [varchar](255) NULL,
--	[Field38] [varchar](255) NULL,
--	[Field39] [varchar](255) NULL,
--	[Field40] [varchar](255) NULL,
--	[Field41] [varchar](255) NULL,
--	[Field42] [varchar](255) NULL,
--	[Field43] [varchar](255) NULL,
--	[Field44] [varchar](255) NULL,
--	[Field45] [varchar](255) NULL,
--	[Field46] [varchar](255) NULL,
--	[Field47] [varchar](255) NULL,
--	[Field48] [varchar](255) NULL,
--	[Field49] [varchar](255) NULL,
--	[Field50] [varchar](255) NULL,
--	[Field51] [varchar](255) NULL,
--	[Field52] [varchar](255) NULL,
--	[Field53] [varchar](255) NULL,
--	[Field54] [varchar](255) NULL,
--	[Field55] [varchar](255) NULL,
--	[Field56] [varchar](255) NULL,
--	[Field57] [varchar](255) NULL,
--	[Field58] [varchar](255) NULL,
--	[Field59] [varchar](255) NULL,
--	[Field60] [varchar](255) NULL,
--	[Field61] [varchar](255) NULL,
--	[Field62] [varchar](255) NULL,
--	[Field63] [varchar](255) NULL,
--	[Field64] [varchar](255) NULL,
--	[Field65] [varchar](255) NULL,
--	[Field66] [varchar](255) NULL,
--	[Field67] [varchar](255) NULL,
--	[Field68] [varchar](255) NULL,
--	[Field69] [varchar](255) NULL,
--	[Field70] [varchar](255) NULL,
--	[EventClaimID] [varchar](255) NULL,
--	[EventClaimStatus] [varchar](255) NULL,
--	[EventClaimCloseDate] [datetime] NULL,
--	EffectiveDate datetime null
--)

--insert into #ArchiveDataIOGenericFMLAHistory
--           ([mapArchiveBeginDate]
--           ,[mapArchiveEndDate]
--           ,[mapJobID]
--           ,[mapJobRunLogID]
--           ,[mapDirectionFlag]
--           ,[mapSystemID]
--           ,[mapClientID]
--           ,[mapRecordType]
--           ,[mapActionCode]
--           ,[mapErrorCode]
--           ,[mapArchiveBeginLogID]
--           ,[mapArchiveEndLogID]
--           ,[mapArchiveDeleteLogID]
--           ,[mapArchiveIsCurrent]
--           ,[mapArchiveIsDeleted]
--           ,[KeyField1]
--           ,[KeyField2]
--           ,[KeyField3]
--           ,[Field1]
--           ,[Field2]
--           ,[Field3]
--           ,[Field4]
--           ,[Field5]
--           ,[Field6]
--           ,[Field7]
--           ,[Field8]
--           ,[Field9]
--           ,[Field10]
--           ,[Field11]
--           ,[Field12]
--           ,[Field13]
--           ,[Field14]
--           ,[Field15]
--           ,[Field16]
--           ,[Field17]
--           ,[Field18]
--           ,[Field19]
--           ,[Field20]
--           ,[Field21]
--           ,[Field22]
--           ,[Field23]
--           ,[Field24]
--           ,[Field25]
--           ,[Field26]
--           ,[Field27]
--           ,[Field28]
--           ,[Field29]
--           ,[Field30]
--           ,[Field31]
--           ,[Field32]
--           ,[Field33]
--           ,[Field34]
--           ,[Field35]
--           ,[Field36]
--           ,[Field37]
--           ,[Field38]
--           ,[Field39]
--           ,[Field40]
--           ,[Field41]
--           ,[Field42]
--           ,[Field43]
--           ,[Field44]
--           ,[Field45]
--           ,[Field46]
--           ,[Field47]
--           ,[Field48]
--           ,[Field49]
--           ,[Field50]
--           ,[Field51]
--           ,[Field52]
--           ,[Field53]
--           ,[Field54]
--           ,[Field55]
--           ,[Field56]
--           ,[Field57]
--           ,[Field58]
--           ,[Field59]
--           ,[Field60]
--           ,[Field61]
--           ,[Field62]
--           ,[Field63]
--           ,[Field64]
--           ,[Field65]
--           ,[Field66]
--           ,[Field67]
--           ,[Field68]
--           ,[Field69]
--           ,[Field70]
--           ,[EventClaimID]
--           ,[EventClaimStatus]
--           ,[EventClaimCloseDate]
--		   ,EffectiveDate)
--SELECT [mapArchiveBeginDate]
--      ,[mapArchiveEndDate]
--      ,[mapJobID]
--      ,[mapJobRunLogID]
--      ,[mapDirectionFlag]
--      ,[mapSystemID]
--      ,[mapClientID]
--      ,[mapRecordType]
--      ,[mapActionCode]
--      ,[mapErrorCode]
--      ,[mapArchiveBeginLogID]
--      ,[mapArchiveEndLogID]
--      ,[mapArchiveDeleteLogID]
--      ,[mapArchiveIsCurrent]
--      ,[mapArchiveIsDeleted]
--      ,[KeyField1]
--      ,[KeyField2]
--      ,[KeyField3]
--      ,[Field1]
--      ,[Field2]
--      ,[Field3]
--      ,[Field4]
--      ,[Field5]
--      ,[Field6]
--      ,[Field7]
--      ,[Field8]
--      ,[Field9]
--      ,[Field10]
--      ,[Field11]
--      ,[Field12]
--      ,[Field13]
--      ,[Field14]
--      ,[Field15]
--      ,[Field16]
--      ,[Field17]
--      ,[Field18]
--      ,[Field19]
--      ,[Field20]
--      ,[Field21]
--      ,[Field22]
--      ,[Field23]
--      ,[Field24]
--      ,[Field25]
--      ,[Field26]
--      ,[Field27]
--      ,[Field28]
--      ,[Field29]
--      ,[Field30]
--      ,[Field31]
--      ,[Field32]
--      ,[Field33]
--      ,[Field34]
--      ,[Field35]
--      ,[Field36]
--      ,[Field37]
--      ,[Field38]
--      ,[Field39]
--      ,[Field40]
--      ,[Field41]
--      ,[Field42]
--      ,[Field43]
--      ,[Field44]
--      ,[Field45]
--      ,[Field46]
--      ,[Field47]
--      ,[Field48]
--      ,[Field49]
--      ,[Field50]
--      ,[Field51]
--      ,[Field52]
--      ,[Field53]
--      ,[Field54]
--      ,[Field55]
--      ,[Field56]
--      ,[Field57]
--      ,[Field58]
--      ,[Field59]
--      ,[Field60]
--      ,[Field61]
--      ,[Field62]
--      ,[Field63]
--      ,[Field64]
--      ,[Field65]
--      ,[Field66]
--      ,[Field67]
--      ,[Field68]
--      ,[Field69]
--      ,[Field70]
--      ,[EventClaimID]
--      ,[EventClaimStatus]
--      ,[EventClaimCloseDate]
--	  ,convert(datetime,Field4) as EffectiveDate
--  FROM [dbo].[ArchiveDataIOGenericFMLAHistory]
--where mapJobID = @intJobID
--and mapJobRunLogID <= @RestoreArchiveFromLoadLogID
--And mapRecordType = 'DT'
--And mapDirectionFlag = 0
--And mapErrorCode Is Null
--and mapActionCode In ('A','C')
--And KeyField2 <> 'LOA'

--Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

--Set @varLogMsg = 'Create index on #ArchiveDataIOGenericFMLAHistory'	

--create clustered index ix_ArchiveDataIOGenericFMLAHistory_KeyField1EffectiveDate on #ArchiveDataIOGenericFMLAHistory (KeyField1, EffectiveDate)

--Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


--Set @varLogMsg = 'Create temp table #MinimumPeriodIDs'	


--create table #MinimumPeriodIDs
--(
--	EventID		int,
--	MinimumPeriodID	int
--)


--insert into #MinimumPeriodIDs
--select #TmpAllLeaves.EventID,
--	min(#TmpAllLeaves.PeriodId)
--From #TmpAllLeaves
--	Left Outer Join #ArchiveDataIOGenericFMLAHistory D2
--		On	D2.mapJobID = @intJobID
--		--And D2.mapRecordType = 'DT'
--		--And D2.mapDirectionFlag = 0
--		--And D2.mapErrorCode Is Null
--		--And D2.mapActionCode In ('A','C')
--		And D2.KeyField1 = #TmpAllLeaves.EventID
--		--And D2.KeyField2 <> 'LOA'
--		And Convert (VarChar(8),Cast (#TmpAllLeaves.BeginDate As DateTime),112) > IsNull(D2.Field4,'19000101')
--group by EventID

--Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

--Set @varLogMsg = 'Create index on temp table #MinimumPeriodIDs'	

--create index ix_MinimumPeriodIDs_EventID on #MinimumPeriodIDs (EventID)

--Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

--Set @varLogMsg = 'Delete from #TmpAllLeaves'	


--Delete T
--From #TmpAllLeaves T
--Where
--	T.PeriodID Not In ( Select T1.PeriodID
--						From #TmpAllLeaves T1
--						Left Outer Join #ArchiveDataIOGenericFMLAHistory D2
--							On	D2.mapJobID = @intJobID
--							And D2.KeyField1 = T1.EventID
--							And T1.BeginDate > isnull(D2.EffectiveDate,'19000101')
--						Where
--								T1.EventID = T.EventID
--								And Not (Select Top 1 T12.PeriodId
--										From #TmpAllLeaves T12
--									 Where (T12.EventID = T1.EventId
--										And T12.BeginDate > isnull(D2.EffectiveDate,'19000101')
--										And (   (    T12.PeriodID = (Select Max (T13.PeriodId) 
--																	From #TmpAllLeaves T13 
--																	Where T13.EventID = T12.EventID 
--																		And T13.PeriodID < T1.PeriodID 	
--																		And T1.BeginDate > isnull(D2.EffectiveDate,'19000101'))
--												And T12.LeaveTypeClassification <> T1.LeaveTypeClassification))
--											)
--											or T1.PeriodID = (Select Min (T13.PeriodId) 
--																From #TmpAllLeaves T13 
--																Where T13.EventID = T1.EventID 	
--																	And T13.BeginDate > isnull(D2.EffectiveDate,'19000101')
--																)
--												) Is Null)


--Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

--Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


--- Original before QC #206831 changes.


--Delete T
--From #TmpAllLeaves T
--Where
--	T.PeriodID Not In ( Select T1.PeriodID
--						From #TmpAllLeaves T1
--						Left Outer Join ArchiveDataIOGenericFMLAHistory D2
--							On	D2.mapJobID = @intJobID
--							And D2.mapRecordType = 'DT'
--							And D2.mapDirectionFlag = 0
--							And D2.mapErrorCode Is Null
--							And D2.mapActionCode In ('A','C')
--							And D2.KeyField1 = T1.EventID
--							And D2.KeyField2 <> 'LOA'
--							And Convert (VarChar(8),Cast (T1.BeginDate As DateTime),112) > IsNull(D2.Field4,'19000101')
--						Where
--								T1.EventID = T.EventID
--								And Not (Select Top 1 T12.PeriodId
--							 From #TmpAllLeaves T12
--							 Where T12.EventID = T1.EventId
--							And Convert (VarChar(8),Cast (T12.BeginDate As DateTime),112) > IsNull(D2.Field4,'19000101')
--								And (   (    T12.PeriodID = (Select Max (T13.PeriodId) From #TmpAllLeaves T13 Where T13.EventID = T12.EventID And T13.PeriodID < T1.PeriodID 	And Convert (VarChar(8),Cast (T1.BeginDate As DateTime),112) > IsNull(D2.Field4,'19000101'))
--										 And T12.LeaveTypeClassification <> T1.LeaveTypeClassification))
--									 or T1.PeriodID = (Select Min (T13.PeriodId) From #TmpAllLeaves T13 Where T13.EventID = T1.EventID 	And Convert (VarChar(8),Cast (T13.BeginDate As DateTime),112) > IsNull(D2.Field4,'19000101'))) Is Null)




If @@ERROR != 0 
Begin
	Set @intError = 1 
	Goto ERRORHANDLER 
End

/******************************************************************
 Detail Record Mapping - 1 LOA
*******************************************************************/
Set @varLogMsg = 'Detail Record Mapping - 1 LOA'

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
	Field3,
	Field4,
	Field5)
Select Distinct
	@intJobID,																	-- mapJobID
	@intJobRunLogID,															-- mapJobRunLogID
	0,																			-- mapDirectionFlag
	@intSystemID,																-- mapSystemID
	@intClientID,																-- mapClientID
	'DT',																		-- mapRecordType
	NULL,																		-- mapActionCode
	NULL,																		-- mapErrorCode
	Right ('0000000000' + Convert (Varchar,Ev.EventID),10) + '-' + Convert (VarChar,TLS.PeriodId),	-- KeyField1
	'LOA',																		-- KeyField2
	Convert (VarChar(8),Cast (TLS.BeginDate As  DateTime),112),					-- KeyField3
	Right ('0000000000' + Convert (Varchar,Ev.EventID),10) + '-' + Convert (VarChar,TLS.PeriodId),				-- LeaveNumber and Extension
	Left (dw.EmployeeIdentifier,charindex (' ',dw.EmployeeIdentifier)-1),		-- EmployeeId
	'LOA',																		-- Action Code
	Convert (VarChar(8),Cast (TLS.BeginDate As  DateTime),112),					-- Effective Date
	TLS.LeaveTypeClassification													-- Reason Code
From DataIOFMLEvent Ev
Inner Join DataIOFMLEmployee Emp
	On	Ev.mapJobID = Emp.mapJobID
	And Ev.EmployeePartyID = Emp.PartyId
Inner Join #TmpAllLeaves TLS
	On 	TLS.EventID = Ev.EventID
Left Outer Join dwMapRecord8 dw
	On	dw.mapJobID = Emp.mapJobID
	And dw.TaxpayerIdentifier = Emp.TaxPayerId
Where	Ev.mapJobID = @intJobID
	And Convert (VarChar(10),Cast (TLS.BeginDate As  DateTime),112) <= Convert (VarChar, @RunDate, 112)

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

If @@ERROR != 0 
Begin
	Set @intError = 1 
	Goto ERRORHANDLER 
End

/******************************************************************
 Detail Record Mapping - 2 FMLA RTW
*******************************************************************/
Set @varLogMsg = 'Detail Record Mapping - 2 RTW/Closures'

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
	Field3,
	Field4,
	Field5)
Select Distinct
	@intJobID,																										-- mapJobID
	@intJobRunLogID,																								-- mapJobRunLogID
	0,																												-- mapDirectionFlag
	@intSystemID,																									-- mapSystemID
	@intClientID,																									-- mapClientID
	'DT',																											-- mapRecordType
	NULL,																											-- mapActionCode
	NULL,																											-- mapErrorCode
	Ev.EventID,																										-- KeyField1
	Case
		When Ev.RTWDate Is Not Null And RTWDateTypeCode	= 'C' Then 'RETURN/LOA'
		Else 'CLOSURE'
	End,																											-- KeyField2
	Convert (VarChar(8),Case
						When Ev.RTWDate Is Not Null And RTWDateTypeCode	= 'C' Then  Cast (Ev.RTWDate As DateTime)
							Else DateAdd (dd,1,TLS.EndDate) 
						End,112),																					-- KeyField3
	Right ('0000000000' + Convert (Varchar,Ev.EventID),10) + '-0',													-- LeaveNumber and Extension
	Left (dw.EmployeeIdentifier,charindex (' ',dw.EmployeeIdentifier)-1),											-- EmployeeId
	Case
		When Ev.RTWDate Is Not Null And RTWDateTypeCode	= 'C' Then 'RETURN/LOA'
		Else 'CLOSURE'
	End,																											-- Action Code
	Convert (VarChar(8),Case
							When Ev.RTWDate Is Not Null And RTWDateTypeCode	= 'C' Then  Cast (Ev.RTWDate As DateTime)
							Else DateAdd (dd,1,TLS.EndDate) 
						End,112),																					-- Effective Date
	TLS.LeaveTypeClassification																						-- Reason Code
From DataIOFMLEvent Ev
Inner Join DataIOFMLEmployee Emp
	On	Ev.mapJobID = Emp.mapJobID
	And Ev.EmployeePartyID = Emp.PartyId
Inner Join #TmpCloseLeaves TLS
	On 	TLS.EventID = Ev.EventID
Left Outer Join dwMapRecord8 dw
	On	dw.mapJobID = Emp.mapJobID
	And dw.TaxpayerIdentifier = Emp.TaxPayerId
Where	Ev.mapJobID = @intJobID
	And (   Ev.OpenLeaveIndicatorCode = 'C'
		 Or Ev.RTWDateTypeCode = 'C')
	And	Convert (VarChar(8),Case
								When Ev.RTWDate Is Not Null And RTWDateTypeCode	= 'C' Then  Cast (Ev.RTWDate As DateTime)
								Else DateAdd (dd,1,TLS.EndDate) 
							End,112) <= Convert (VarChar, @RunDate, 112)

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

If @@ERROR != 0 
Begin
	Set @intError = 1 
	Goto ERRORHANDLER 
End

Return

ErrorHandler:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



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
