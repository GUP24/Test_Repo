Create Procedure stage.sp_TCS_JobLogic_TimeWarner_P01_Payroll  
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
Begin
  
/******************************************************************  
Purpose : This Proc will run job-specific logic for the TimeWarner P01  
  
Inputs  :	ClientID  
			JobID  
			TestMode  
			AuditMode  
			TrackChanges  
    
Returns :   None  
  
Authors : Sean Macklin	12-Jan-2011
  
History:   
  
Notes:    
  
*******************************************************************/  
  
Declare @intError	int
Declare @varMessage	varchar(255)  
Declare @varSPName	varchar(50)  
  
Declare @varStoredProc	varchar(200)  
Declare @varLogMsg		varchar(500)  
Declare @varDWGroupID	varchar(20)  
Declare @key			varchar(30)  
Declare @DetailRecords	int  


/*  
 DECLARE @intClientID  int  
 DECLARE @intJobID   int  
 DECLARE @intJobRunLogID  int  
 DECLARE @intTestMode  int  
 DECLARE @intAuditMode  int  
 DECLARE @intTrackChanges int  
 
 SET  @intClientID  = 22026
 SET  @intJobID    = 1471
 SET  @intJobRunLogID  = -1  
 SET  @intTestMode   = 1  
 SET  @intAuditMode  = 0  
 SET  @intTrackChanges = 0  
*/  
  
  
SET @varStoredProc = 'sp_TCS_JobLogic_TimeWarner_P01_Payroll'   

/******************************************************************  
  Get Prior Weekly Pay Period Dates  
*******************************************************************/  
   
SET @varLogMsg = 'Get Prior Weekly Pay Period Dates'   
  
Declare @RunDate DateTime
Declare @Monday	DateTime
Declare @Sunday	DateTime
Declare @Saturday	DateTime
  
Set @RunDate = GetDate()  
Set @Monday = (DateAdd(Week, DateDiff(Week, 0, @RunDate) - 1,0))  
Set @Monday = Case 
				When datepart (dw,@RunDate) = 6 Then DateAdd(Week, DateDiff(Week, 0, @RunDate) ,0)    
				Else DateAdd(Week, DateDiff(Week, 0, @RunDate) - 1,0)
			  End
Set @Sunday = DateAdd(ms, -2,DateAdd(dd, 7, @Monday))  
Set @Saturday = DateAdd(dd, -1, @Sunday)  
  
If @@ERROR != 0
	Begin
		Set @intError = 1    
		Goto ERRORHANDLER    
	End
 
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg   
  
/******************************************************************    
  Exclude Historic Data Items  
*******************************************************************/    
SET @varLogMsg = 'Exclude Historic Data Items - Component Payee';  
  
  
Update DataIOComponentPayee
	Set mapErrorCode   = 70  
From DataIOComponentPayee COMP  
Inner Join (Select	[mapRecordId],   
					Rank() Over (Partition By [ClaimId] Order By BeginDate Desc) As ActivityRank
			From DataIOComponentPayee   
			Where mapJobID = @intJobID and mapClientID = @intClientID and mapDirectionFlag = 0 and mapErrorCode Is Null) AS Latest  
	on Latest.mapRecordId = COMP.mapRecordId  
Where Latest.ActivityRank > 1  

Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

/******************************************************************  
  Header Record Mapping  
*******************************************************************/  
Set @varLogMsg = 'Header Record Mapping'   

Select @key = convert(varchar, getdate(), 121)  
  
Select @key = Replace(@key, '-','')  
Select @key = Replace(@key, ' ','')  
Select @key = Replace(@key, ':','')  
Select @key = Replace(@key, '.','')  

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
	@intJobID,								-- mapJobID  
	@intJobRunLogID,						-- mapJobRunLogID  
	0,										-- mapDirectionFlag  
	@intSystemID,							-- mapSystemID  
	@intClientID,							-- mapClientID  
	'HD',									-- mapRecordType  
	NULL,									-- mapActionCode  
	NULL,									-- mapErrorCode  
	@key,									-- KeyField1  
	@key,									-- KeyField2  
	@key,									-- KeyField3
	'1',									-- RecordType
	Replace (Convert (Char(10),@RunDate,101),'/',''),		-- RunDate
	Replace (Convert (Char(10),@Monday,101),'/',''),		-- Previous Monday
	Replace (Convert (Char(10),@Sunday,101),'/','')			-- Previous Sunday

If @@ERROR != 0
	Begin
		Set @intError = 1    
		Goto ERRORHANDLER    
	End

Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   

/******************************************************************  
  Detail Record Mapping  
*******************************************************************/  
   
SET @varLogMsg = 'Detail Record Mapping'   
  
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
	Field13,
	Field15)
Select Distinct
	@intJobID,															-- mapJobID  
	@intJobRunLogID,													-- mapJobRunLogID  
	0,																	-- mapDirectionFlag  
	@intSystemID,														-- mapSystemID  
	@intClientID,														-- mapClientID  
	'DT',																-- mapRecordType  
	NULL,																-- mapActionCode  
	NULL,																-- mapErrorCode  
	CP.SubscriberID,													-- KeyField1  
	CP.ClaimID,															-- KeyField2  
	CP.BeginRowDate,													-- KeyField3
	'6',																-- RecordType
	Replace (ME.SSN,'-',''),											-- SSN
	ME.NameLast,														-- LastName
	ME.NameFirst,														-- FirstName
	IA.DivisionID,														-- DivisionNumber
	Convert (Char(10),CP.PaymentPeriodBeginDate,101),					-- BenefitBeginDate
	Convert (Char(10),CP.PaymentPeriodEndDate,101),						-- BenefitEndDate
	Sum (Case
		When CPD.ComponentCode In ('BB','PBB','RBB','RHBBB')
			or COMPRef.ComponentCategoryCode In ('ADD','BEN','MIN') Then
			IsNull (CPD.ComponentAmount,0)
		Else 0
	End),																-- GrossBenefitAmountforperiod
	Sum (Case
		When CPD.ComponentCode In ('WCP','WCT') Then
			IsNull (CPD.ComponentAmount,0)
		Else 0
	End),																-- WCOffsetAmountforperiod
	Sum (Case
		When CPD.ComponentCode In ('ETSS','FSS','PSS','SSR') Then
			IsNull (CPD.ComponentAmount,0)
		Else 0
	End),																-- SSDIOffsetAmountforperiod
	Sum (Case
		When CPD.ComponentCode = 'SD' And COMPRef.ComponentCategoryCode = 'OFF' Then
			IsNull (CPD.ComponentAmount,0)
		Else 0
	End),																-- StateDisabilityOffsetAmountForPeriod
	Sum (Case
		When (COMPRef.ComponentCategoryCode = 'OFF' And CPD.ComponentCode Not In ('SD','PER','WCP','WCT','ETSS','FSS','PSS','SSR'))
			Or  CPD.ComponentCode = 'OVPR'  Then
			IsNull (CPD.ComponentAmount,0)
		Else 0
	End),																-- AllotherOffsetAmountsforperiodincludingOverpaymentReductions
	Sum (Case
		When CPD.ComponentCode = 'PER' Then
			IsNull (CPD.ComponentAmount,0)
		Else 0
	End),																-- EarningsOffset(deduction)ForPeriod
	Max (IsNull (cp.ClaimPaymentAmount,0))								-- CheckAmountforperiod
From DataIOClaimPayment CP
Inner Join DataIOMember ME
		On		ME.SubscriberID = CP.SubscriberID  
			and	ME.mapJobID = CP.mapJobID  
			and	ME.mapDirectionFlag = CP.mapDirectionFlag  
Inner Join DataIOIndividualAgreement IA
		On		IA.SubscriberID = CP.SubscriberID  
			and	IA.mapJobID = CP.mapJobID  
			and IA.ClaimID = CP.ClaimId
			and	IA.mapDirectionFlag = CP.mapDirectionFlag  
Inner Join DataIOClaimPaymentStatus  CPS
		On		CPS.SubscriberID = CP.SubscriberID  
			and	CPS.mapJobID = CP.mapJobID  
			and CPS.ClaimID = CP.ClaimId
			and CPS.ClaimPaymentId = CP.ClaimPaymentId
			and	CPS.mapDirectionFlag = CP.mapDirectionFlag  
Inner Join DataIOClaimPaymentDetail CPD
		On		CPD.SubscriberID = CP.SubscriberID  
			and	CPD.mapJobID = CP.mapJobID  
			and CPD.ClaimID = CP.ClaimId
			and CPD.ClaimPaymentId = CP.ClaimPaymentId
			and	CPD.mapDirectionFlag = CP.mapDirectionFlag  
Inner Join basComponentRefTable COMPRef
		On		COMPRef.mapJobID = CP.mapJobID 
			and	COMPRef.ComponentCode = CPD.ComponentCode
Where CP.mapJobID = @intJobID  
	And CP.mapDirectionFlag = 0 
	And Convert (Char(10),CP.ClaimPaymentRecordCreateTimestamp,112) >= @Monday
	And Convert (Char(10),CP.ClaimPaymentRecordCreateTimestamp,112) <= @Sunday
	And CP.PaymentTypeCode <> 'RIS'
	And CPS.ClaimPaymentStatusCode Not In ('RCOM','SCOM')
	And IA.PayGroupID = '003'
Group By
	CP.SubscriberID,
	CP.ClaimID,
	CP.BeginRowDate,
	Replace (ME.SSN,'-',''),
	ME.NameLast,
	ME.NameFirst,
	IA.DivisionID,
	Convert (Char(10),CP.PaymentPeriodBeginDate,101),
	Convert (Char(10),CP.PaymentPeriodEndDate,101)

Update DataIOGeneric
	Set Field14 = Case
					When Cast (Field8 As Decimal(10,2)) + Cast (Field9 As Decimal(10,2)) + Cast (Field10 As Decimal(10,2)) + Cast (Field11 As Decimal(10,2)) + Cast (Field12 As Decimal(10,2)) + Cast (Field13 As Decimal(10,2)) >= 0 Then
						Right ('00000000000'+ Cast (Cast (Field8 As Decimal(10,2)) + Cast (Field9 As Decimal(10,2)) + Cast (Field10 As Decimal(10,2)) + Cast (Field11 As Decimal(10,2)) + Cast (Field12 As Decimal(10,2)) + Cast (Field13 As Decimal(10,2)) As varchar), 11)
					Else '-' + Right ('0000000000'+ Cast (Abs (Cast (Field8 As Decimal(10,2)) + Cast (Field9 As Decimal(10,2)) + Cast (Field10 As Decimal(10,2)) + Cast (Field11 As Decimal(10,2)) + Cast (Field12 As Decimal(10,2)) + Cast (Field13 As Decimal(10,2))) As varchar), 10)
				  End,
		Field8 = Case
					When CharIndex ('-',Field8) = 0 Then Right ('00000000000'+ Cast (Cast (Field8 As Decimal(10,2)) As varchar), 11)
					Else '-' + Right ('0000000000'+ Cast (Abs (Cast (Field8 As Decimal(10,2))) As varchar), 10)
				 End,
		Field9 = Case
					When CharIndex ('-',Field9) = 0  Then Right ('00000000000'+ Cast (Cast (Field9 As Decimal(10,2)) As varchar), 11)
					Else '-' + Right ('0000000000'+ Cast (Abs (Cast (Field9 As Decimal(10,2))) As varchar), 10)
				 End,
		Field10 = Case
					When CharIndex ('-',Field10) = 0 Then Right ('00000000000'+ Cast (Cast (Field10 As Decimal(10,2)) As varchar), 11)
					Else '-' + Right ('0000000000'+ Cast (Abs (Cast (Field10 As Decimal(10,2))) As varchar), 10)
				 End,
		Field11 = Case
					When CharIndex ('-',Field11) = 0 Then Right ('00000000000'+ Cast (Cast (Field11 As Decimal(10,2)) As varchar), 11)
					Else '-' + Right ('0000000000'+ Cast (Abs (Cast (Field11 As Decimal(10,2))) As varchar), 10)
				 End,
		Field12 = Case
					When CharIndex ('-',Field12) = 0 Then Right ('00000000000'+ Cast (Cast (Field12 As Decimal(10,2)) As varchar), 11)
					Else '-' + Right ('0000000000'+ Cast (Abs (Cast (Field12 As Decimal(10,2))) As varchar), 10)
				 End,
		Field13 = Case
					When CharIndex ('-',Field13) = 0 Then Right ('00000000000'+ Cast (Cast (Field13 As Decimal(10,2)) As varchar), 11)
					Else '-' + Right ('0000000000'+ Cast (Abs (Cast (Field13 As Decimal(10,2))) As varchar), 10)
				 End,
		Field15 = Case
					When CharIndex ('-',Field15) = 0 Then Right ('00000000000'+ Cast (Cast (Field15 As Decimal(10,2)) As varchar), 11)
					Else '-' + Right ('0000000000'+ Cast (Abs (Cast (Field15 As Decimal(10,2))) As varchar), 10)
				 End
Where
		mapJobID = @intJobId
	and	mapDirectionFlag = 0
	and	mapRecordType = 'DT'

If @@ERROR != 0
	Begin
		Set @intError = 1    
		Goto ERRORHANDLER    
	End

Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   
  
/******************************************************************  
  Trailer Record Mapping  
*******************************************************************/  
Set @varLogMsg = 'Trailer Record Mapping'   

Select @key = convert(varchar, getdate(), 121)  
  
Select @key = Replace(@key, '-','')  
Select @key = Replace(@key, ' ','')  
Select @key = Replace(@key, ':','')  
Select @key = Replace(@key, '.','')  

Select @DetailRecords = Count(*)  
From DataIOGeneric  
Where	mapJobID = @intJobID  
	and	mapJobRunLogID = @intJobRunLogID  
	and mapRecordType = 'DT'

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
	Field2)
Select Distinct  
	@intJobID,												-- mapJobID  
	@intJobRunLogID,										-- mapJobRunLogID  
	0,														-- mapDirectionFlag  
	@intSystemID,											-- mapSystemID  
	@intClientID,											-- mapClientID  
	'TR',													  
	NULL,													  
	NULL,													-- mapErrorCode  
	@key,													-- KeyField1  
	@key,													-- KeyField2  
	@key,													-- KeyField3
	'9',													-- RecordType
	Right ('        '+ Cast (@DetailRecords As varchar), 8)	-- Number of Records
--	Cast (@DetailRecords As varchar)						-- Number of Records
--	Right ('00000000'+ Cast (@DetailRecords As varchar), 8)	-- Number of Records
						  
If @@ERROR != 0
	Begin
		Set @intError = 1    
		Goto ERRORHANDLER    
	End

Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   
   
RETURN  
  
ERRORHANDLER:  
 --Get the SP name  
 SELECT @varSPName = object_name(@@procid)  
  
 -- Store the Error Message in the var  
 SELECT @varMessage =   
  CASE @intError  
   WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'  
   ELSE 'General Error at ' + Cast(@intError as varchar)  
  END  
  
 --This will Raise the Error with the SP Name :: Error Message Set Above  
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')  
   
 /*************************************************************************  
  Log Error and Conclude Job Logging to mapDataProcessorMonitor  
 *************************************************************************/  
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0  
   
   
 RAISERROR(@varMessage, 16, 1)  
  
 RETURN  
End


go
dba.stagetodbo
go
