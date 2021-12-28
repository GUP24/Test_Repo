Create Procedure stage.sp_TCS_JobLogic_RexelHoldings_FML
						(
							@intClientID		as int,
							@intJobID		as int,
							@intSystemID		as int,
							@intJobRunLogID		as int,
							@intTestMode		as int,
							@intAuditMode		as int,
							@intTrackChanges	as int
						)


As
Begin

/******************************************************************
Purpose	:	This Proc will run job-specific logic for Rexel Holdings 

Inputs	:	ClientID
		JobID
		TestMode
		AuditMode
		TrackChanges
		
Returns	:	None

Authors	:	Richard Collins		31-Jan-2014

History	:	

Notes	:	New Feed QC #188782

*******************************************************************/

Declare	@intError				int
Declare	@varMessage				varchar(255)
Declare	@varSPName				varchar(50)

Declare @varStoredProc				varchar(200)
Declare @varLogMsg				varchar(500)
Declare @vcRegValue				varchar(255)  
Declare @dteRunDate				DateTime
Declare @dteReportingPeriodStart		DateTime
Declare @dteReportingPeriodEnd			DateTime
Declare @key					varchar(30)  

DECLARE @intCountOfDetailRecords 		int

/*
	DECLARE	@intClientID		int
	DECLARE	@intJobID		int
	DECLARE	@intJobRunLogID		int
	DECLARE	@intTestMode		int
	DECLARE	@intAuditMode		int
	DECLARE	@intTrackChanges	int

	SET 	@intClientID		= 22056
	SET	@intJobID 		= 3336
	SET	@intJobRunLogID		= -1
	SET	@intTestMode 		= 1
	SET	@intAuditMode		= 0
	SET	@intTrackChanges	= 0
*/


Set @varStoredProc	= object_name(@@procid)	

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

Set @varLogMsg = 'Leave Event Header Record Mapping'   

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
	KeyField3,
	Field1,								
	Field2,
	Field3
	)
Select Distinct
	@intJobID,							-- mapJobID  
	@intJobRunLogID,						-- mapJobRunLogID  
	0,								-- mapDirectionFlag  
	@intSystemID,							-- mapSystemID  
	@intClientID,							-- mapClientID  
	'H',								-- mapRecordType  
	'A',								-- mapActionCode  
	NULL,								-- mapErrorCode  
	@key,								-- KeyField1  
	@key,								-- KeyField2  
	@key,								-- KeyField3
	'H',								-- Record Type 			(Field1)
	'036225',							-- Customer Number
	convert(varchar,@dteRunDate,112)	-- Run Date
	

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))


If @@ERROR != 0
	Begin
		Set @intError = 1    
		Goto ERRORHANDLER    
	End

Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg




/******************************************************************  
  Cancer Treatment Centers FML Leave Event Details (LED)
  Record Mapping
*******************************************************************/  
Set @varLogMsg = 'Detail Record Mapping'   

Select @key = 'D'

;with cte as
(
select ev.EventID,
	lv.PeriodID,
	 case
		when Rfl.ShortDescription = 'MILITARY CAREGIVER' then 'FMF'
		when rfl.ShortDescription = 'Military' and lc.LongDescription in ('Military','Military/Corporate','Corporate') and pt.ShortDescription = 'Rexel Military Leave'
			then 'MIL'
		when rfl.ShortDescription = 'EE Health' and lc.LongDescription like '%wc%' and lc.LongDescription like '%fml%'
			then 'FWC'
		when rfl.ShortDescription = 'EE Health' and lc.LongDescription like '%wc%' 
			then 'WCP'
		when rfl.ShortDescription in ('EE Health','PREGNANCY-RELATED') AND LC.LongDescription LIKE '%std%' then 'STD'
		when rfl.ShortDescription = 'EE Health' and pt.ShortDescription = 'Rexel Non-FMLA' then 'PER'
		when rfl.ShortDescription = 'EE Health' then 'HEA'
		when rfl.ShortDescription <> 'EE Health' then 'FMF'
			end as ADPReason,
	convert(datetime,lv.BeginDate) as BeginDate,
	emp.EmployeeID,
	convert(datetime,ev.RTWDate) as RTWDate,
	Ev.OpenLeaveIndicatorCode,
	rfl.ShortDescription as RFLShortDescription,
	convert(datetime,ev.LastWorkDate) as LastWorkDate
  FROM DataIOFMLEvent Ev
  INNER JOIN DataIOFMLLeave Lv
  	ON 	Lv.mapJobID		= Ev.mapJobID
  	And 	Lv.EventID 		= Ev.EventID
	inner join DataIOFMLRefLeaveClassification lc
		on lc.mapjobid = lv.mapJobID
			and lv.ClassificationID = lc.ClassificationID
			and lc.LongDescription not like '%ada%'
			and len(ltrim(rtrim(lc.longDescription))) > 0
  INNER JOIN DataIOFMLLeaveProtectionStatus Lps
  	ON	Lps.EventID = Lv.EventID
  	AND Lps.PeriodID = Lv.PeriodID
	inner join DataIOFMLRefLeaveProtectionType pt
		on pt.mapJobID = lps.mapJobID
			and lps.ProtectionTypeID = pt.ProtectionTypeID
	inner join DataIOFMLRefReasonForLeave rfl
		on rfl.mapjobid = ev.mapjobid
			and ev.reasonforleaveid = rfl.id
	Inner Join DataIOFMLEmployee Emp    
		  On    Ev.mapJobID = Emp.mapJobID    
		  And Ev.EmployeePartyID = Emp.PartyId 

  WHERE Ev.mapJobID = @intJobID
AND Lps.ProtectionStatusDescription = 'Approved'
AND Lv.PeriodTypeCode = 'FULL'
)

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
	Field1,							       
	Field6,							       
	Field7,							       
	Field8,							       
	Field12,						       
	Field15,						       
	Field17,						       
	Field21,						       
	Field23,
	Field60,
	Field61,
	Field62,
	Field63,
	Field64				       
	)

SELECT DISTINCT
	@intJobID,							-- mapJobID  
	@intJobRunLogID,						-- mapJobRunLogID  
	0,								-- mapDirectionFlag  
	@intSystemID,							-- mapSystemID  
	@intClientID,							-- mapClientID  
	@key,								-- mapRecordType  
	NULL,								-- mapActionCode  
	NULL,								-- mapErrorCode  
	convert(varchar(100),EventID) + '-' + convert(varchar,PeriodID) + '~' + OpenLeaveIndicatorCode,							-- KeyField1  
	convert(varchar,BeginDate,112),							-- KeyField2  
	--convert(varchar,convert(datetime,isnull(RTWDate,'19000101')),112),							-- KeyField3
	ADPReason,							-- KeyField3
	'A',								-- Field1
	ltrim(rtrim(EmployeeID)),							-- Field 6
	'TAM',								-- Field 7
	convert(varchar,EventID),			-- Field 8
	'C',								-- Field 12
	'APPR',								-- field 15
	convert(varchar,BeginDate,112),							-- Field 17
	'LOA',								-- Field 21
	ADPReason,							-- Field 23
	convert(varchar,PeriodID),			-- Field 60
	OpenLeaveIndicatorCode,				-- Field 61
	convert(varchar,RTWDate,112),							-- Field 62
	RFLShortDescription,					-- Field 63
	convert(varchar,LastWorkDate,112)	-- Field64		
from cte
where BeginDate <= @dteRunDate

select @intCountOfDetailRecords = @@ROWCOUNT


Set @varLogMsg = @varLogMsg + ' - ' + Cast (@intCountOfDetailRecords As VarChar(10))


If @@ERROR != 0
	Begin
		Set @intError = 1    
		Goto ERRORHANDLER    
	End

Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


Set @varLogMsg = 'Leave Event Trailer Record Mapping'   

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
	Field1,								-- Record Type			(Field1)
	Field2								-- Start Date			(Field2)
	)
Select Distinct
	@intJobID,							-- mapJobID  
	@intJobRunLogID,						-- mapJobRunLogID  
	0,								-- mapDirectionFlag  
	@intSystemID,							-- mapSystemID  
	@intClientID,							-- mapClientID  
	'T',								-- mapRecordType  
	'A',								-- mapActionCode  
	NULL,								-- mapErrorCode  
	@key,								-- KeyField1  
	@key,								-- KeyField2  
	@key,								-- KeyField3
	'T',								-- Record Type 			(Field1)
	@intCountOfDetailRecords					-- Count of Detail Records 	(Field2)
	

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))


If @@ERROR != 0
	Begin
		Set @intError = 1    
		Goto ERRORHANDLER    
	End

Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg



RETURN

ErrorHandler:
	--Get the SP Name from the SysObjects Table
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
Go


Exec dba.StageToDBO
Go
