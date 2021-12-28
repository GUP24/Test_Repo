Create Procedure stage.sp_TCS_JobLogic_NYLife_StateDisability
	(
		@intClientID as int,
		@intJobID as int,
		@intSystemID as int,
		@intJobRunLogID as int,
		@intTestMode as int,
		@intAuditMode as int,
		@intTrackChanges as int
	)

As Begin

/******************************************************************
Purpose :
This Procedure will run job specific logic for the New York Life State Disability Feed

Inputs : ClientID
		JobID 
		TestMode 
		AuditMode 
		TrackChanges 

Returns : None

Authors : Sean Macklin 26-Mar-2013

History:  Richard W Collins 19-Mar-2014
		  QC #190939 - Exclude HI from NY State Offset from the file feed


Notes:
*******************************************************************/ 
Declare @intError int
Declare @varMessage varchar(255)
Declare @varSPName varchar(50)

Declare @varStoredProc varchar(200)
Declare @varLogMsg varchar(500)
Declare @varDWGroupID varchar(20)
Declare @key varchar(30)
Declare @DetailRecords int
Declare @iRowCount Int
Declare @vcRegValue varchar(255)
Declare @dteRunDate DateTime
Declare @dteStartDate DateTime
Declare @dteEndDate DateTime
Declare @dtePayrollEndDate DateTime

/*
	DECLARE @intClientID int 
	DECLARE @intJobID int 
	DECLARE @intJobRunLogID int 
	DECLARE @intTestMode int 
	DECLARE @intAuditMode int 
	DECLARE @intTrackChanges int 
	
	SET @intClientID = 22034
	SET @intJobID = 2925
	SET @intJobRunLogID = -1
	SET @intTestMode = 0
	SET @intAuditMode = 0
	SET @intTrackChanges = 1
*/ 
 
Set @varStoredProc = OBJECT_NAME(@@PROCID)  

Set Dateformat MDY 
 
Begin Try 

	/****************************************************************** 
	 Set Run Date 
	*******************************************************************/ 
	Set @varLogMsg = 'Set Run Date' 
	 
	Exec sp_mapGetDBRegValue
			@intClientID, 
			 @intJobID, 
			 'JobRunDate', 
			@vcRegValue OUTPUT 
	 
	If (@vcRegValue Is Null or IsDate(@vcRegValue) = 0) 
	Begin
		SET @dteRunDate = GetDate()
	End
	Else
	Begin
		Set @dteRunDate = Convert (DateTime, @vcRegValue) 
	End

	Set @dteStartDate = @dteRunDate - datepart (dw,@dteRunDate) + 2
	Set @dteEndDate = @dteRunDate - datepart (dw,@dteRunDate) + 6

	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
	 
	/****************************************************************** 
	 Create Header Record
	*******************************************************************/ 
	Set @varLogMsg = 'Create Header Record' 

	Insert Into DataIOGenericFMLA (
		mapDataChangeDate, 
		mapJobID, 
		mapJobRunLogID, 
		mapDirectionFlag, 
		mapSystemID, 
		mapClientID, 
		mapRecordType, 
		KeyField1, 
		KeyField2, 
		KeyField3, 
		Field1, 
		Field2, 
		Field3, 
		Field4)
	Select
		GetDate(),
		@intJobID,
		@intJobRunLogID,
		'0',
		@intSystemID,
		@intClientID,
		'H',												-- MapRecordType
		'H',												-- KeyField1 
		'H',												-- KeyField2 
		'H',												-- KeyField3 
		'H',												-- HIndicator
		REPLACE(CONVERT(VARCHAR(20),GETDATE(),101),'/',''),	-- CurrentDate
		'UNUMStateDisability',								-- SYSID
		NULL												-- Filler

	Set @varLogMsg = @varLogMsg + ' - ' + Convert (Varchar,@@RowCount)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
	 
	/****************************************************************** 
	Create Detail Record
	*******************************************************************/ 
	Set @varLogMsg = 'Detail Insert' 
	 
	Insert Into DataIOGenericFMLA (
		mapDataChangeDate, 
		mapJobID, 
		mapJobRunLogID, 
		mapDirectionFlag, 
		mapSystemID, 
		mapClientID, 
		mapRecordType, 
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
		Field11) 
	Select Distinct
		GetDate(),
		@intJobID,
		@intJobRunLogID,
		'0',
		@intSystemID,
		@intClientID,
		'D',
		Cl.ClaimID,																							-- KeyField1 
		Cl.ClaimID,																							-- KeyField2
		TCSInd.EmployeeID,																					-- KeyField3 
		'D',																								-- DIndicator
		Null,																								-- SSN
		Right ('0000000000' + Cast (Cast (Abs(Case 
												When TCSInd.WorkStateProvince in ('WA', 'CA') 
													Then CPD.PlanEarningsAmount
												Else CPD.ComponentAmount
											  End) * 100 As Int) As VarChar(10)),10),		-- Amount
		Case 
			When 
				Case 
					When TCSInd.WorkStateProvince in ('WA', 'CA') 
						Then CPD.PlanEarningsAmount * -1 
					Else CPD.ComponentAmount 
				End < 0 
					Then '+' 
			Else '-' 
		End,	-- AmountSign
		Convert (VarChar(8),@dteStartDate,112),																-- BeginDate
		Convert (VarChar(8),@dteEndDate,112),																-- EndDate
		case
				when TCSInd.WorkStateProvince = 'WA'
					then 'WA PFML'
				when TCSInd.WorkStateProvince = 'MA' 
					then 'MA PFML'
				else
					RTrim (TCSInd.WorkStateProvince) + '-DIS'
		end,															-- VendorWageTypeID
		Null,																								-- VendorSpecific
		TCSInd.EmployeeID,																					-- PerNr
		Null,																								-- WageType
		ME.SSN
	From DataIOClaim CL 
	Inner Join DataIOMember ME 
		On	CL.MemberID = ME.MemberID 
		And	CL.mapJobID = ME.mapJobID 
	Left Outer Join DataIOTCSDemo TCSInd 
		On	Replace (ME.SSN,'-','') = TCSInd.EmployeeTaxPayerID 
		And	ME.mapJobID = TCSInd.mapJobID 
	Inner Join (Select
					CPD2.ClaimID,
					Sum(
						Cast (CPD2.ComponentAmount / dbo.mapGetWorkDaysDiff (CPD2.BeginDate, CPD2.EndDate) * (DateDiff (dd,dbo.mapMaxDate (CPD2.BeginDate,@dteStartDate),dbo.mapMinDate (CPD2.EndDate, @dteEndDate) + 1)) As Decimal (15,2)))  As ComponentAmount,
					Case When Max (STD.PlanEarningsAmount * 0.55)< 1067 Then
						Max (Cast (Round (STD.PlanEarningsAmount * 0.55,2) As money))
					Else
						Max (Case When DateDiff (dd,CPD2.BeginDate,@dteStartDate) > 3 Then
							Cast (1067 / dbo.mapGetWorkDaysDiff (CPD2.BeginDate, CPD2.EndDate) * (DateDiff (dd,dbo.mapMaxDate (CPD2.BeginDate,@dteStartDate),dbo.mapMinDate (CPD2.EndDate, @dteEndDate) + 1)) As Decimal (15,2))
						Else
							(1067)
						End)  
					End As PlanEarningsAmount
				From DataIOClaimPaymentDetail CPD2
				Inner Join basComponentRefTable CRef              
					On	CPD2.ComponentCode = CRef.ComponentCode              
					And	CPD2.mapJobID = CRef.mapJobID              
				Left Outer Join DataIOSTDClaimCoverage STD
					On	STD.mapJobId = CPD2.mapJobId
					And	STD.ClaimId = CPD2.ClaimId
				inner join DataIOClaim CL2 
					on CPD2.mapJobID = CL2.mapJobID
						and CPD2.ClaimID = CL2.ClaimID
				Inner Join DataIOMember ME2 
					On	CL2.MemberID = ME2.MemberID 
					And	CL2.mapJobID = ME2.mapJobID 
				Left Outer Join DataIOTCSDemo TCSInd2 
					On	Replace (ME2.SSN,'-','') = TCSInd2.EmployeeTaxPayerID 
					And	ME2.mapJobID = TCSInd2.mapJobID 
				Where
						CPD2.mapJobID = @intJobID  
					And CRef.ComponentCategoryCode = 'OFF'  
					And ((CPD2.ComponentCode In ('EST','SD','ESTSD')
								and TCSInd2.WorkStateProvince Not In ('WA','MA'))
						or (CPD2.ComponentCode = 'EO'
								and TCSInd2.WorkStateProvince = 'WA')
						or (CPD2.ComponentCode = 'PL'
								and TCSInd2.WorkStateProvince = 'MA'))
					And CPD2.ExtractDate <= @dteEndDate
					And CPD2.ExtractDate >= @dteStartDate
					And CPD2.EndDate >= @dteStartDate
				Group By CPD2.ClaimID) CPD
		On CPD.ClaimID = CL.ClaimId
	Where	CL.mapJobID = @intJobID 
		And CPD.ComponentAmount <> 0
		And RTrim (TCSInd.WorkStateProvince) <> 'NY'
		-- QC #190939
		And RTrim (TCSInd.WorkStateProvince) <> 'HI'

	Set @varLogMsg = @varLogMsg + ' - ' + Convert (Varchar,@@RowCount)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	/****************************************************************** 
	Create WC Detail Record
	*******************************************************************/ 
	Set @varLogMsg = 'WC Detail Insert' 

	Insert Into DataIOGenericFMLA (
		mapDataChangeDate, 
		mapJobID, 
		mapJobRunLogID, 
		mapDirectionFlag, 
		mapSystemID, 
		mapClientID, 
		mapRecordType, 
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
		Field11) 
	Select Distinct
		GetDate(),
		@intJobID,
		@intJobRunLogID,
		'0',
		@intSystemID,
		@intClientID,
		'D',
		Cl.ClaimID,																							-- KeyField1 
		Cl.ClaimID,																							-- KeyField2
		TCSInd.EmployeeID,																					-- KeyField3 
		'D',																								-- DIndicator
		Null,																								-- SSN
		Right ('0000000000' + Cast (Cast (Abs(CPD.ComponentAmount) * 100 As Int) As VarChar(10)),10),		-- Amount
		Case When CPD.ComponentAmount < 0 Then '+' Else '-' End,	-- AmountSign
		Convert (VarChar(8),@dteStartDate,112),																-- BeginDate
		Convert (VarChar(8),@dteEndDate,112),																-- EndDate
		'WC-PAY',															-- VendorWageTypeID
		Null,																								-- VendorSpecific
		TCSInd.EmployeeID,																					-- PerNr
		Null,																								-- WageType
		ME.SSN
	From DataIOClaim CL 
	Inner Join DataIOMember ME 
		On	CL.MemberID = ME.MemberID 
		And	CL.mapJobID = ME.mapJobID 
	Left Outer Join DataIOTCSDemo TCSInd 
		On	Replace (ME.SSN,'-','') = TCSInd.EmployeeTaxPayerID 
		And	ME.mapJobID = TCSInd.mapJobID 
	Inner Join (Select
					CPD2.ClaimID,
					Sum(Case When DateDiff (dd,CPD2.BeginDate,@dteStartDate) > 3 Then
						Cast (CPD2.ComponentAmount / dbo.mapGetWorkDaysDiff (CPD2.BeginDate, CPD2.EndDate) * (DateDiff (dd,dbo.mapMaxDate (CPD2.BeginDate,@dteStartDate),dbo.mapMinDate (CPD2.EndDate, @dteEndDate) + 1)) As Decimal (15,2))
					Else
						(CPD2.ComponentAmount)
					End)  As ComponentAmount,
					Case When Max (STD.PlanEarningsAmount * 0.55)< 1067 Then
						Max (Cast (Round (STD.PlanEarningsAmount * 0.55,2) As money))
					Else
						Max (Case When DateDiff (dd,CPD2.BeginDate,@dteStartDate) > 3 Then
							Cast (1067 / dbo.mapGetWorkDaysDiff (CPD2.BeginDate, CPD2.EndDate) * (DateDiff (dd,dbo.mapMaxDate (CPD2.BeginDate,@dteStartDate),dbo.mapMinDate (CPD2.EndDate, @dteEndDate) + 1)) As Decimal (15,2))
						Else
							(1067)
						End)  
					End As PlanEarningsAmount
				From DataIOClaimPaymentDetail CPD2
				Inner Join basComponentRefTable CRef              
					On	CPD2.ComponentCode = CRef.ComponentCode              
					And	CPD2.mapJobID = CRef.mapJobID              
				Left Outer Join DataIOSTDClaimCoverage STD
					On	STD.mapJobId = CPD2.mapJobId
					And	STD.ClaimId = CPD2.ClaimId
				Where
						CPD2.mapJobID = @intJobID  
					And CRef.ComponentCategoryCode = 'OFF'  
					And CPD2.ComponentCode In ('WC','ESTWC','WCT')
					And CPD2.ExtractDate <= @dteEndDate
					And CPD2.ExtractDate >= @dteStartDate
				Group By CPD2.ClaimID) CPD
		On CPD.ClaimID = CL.ClaimId
	Where	CL.mapJobID = @intJobID 
		And CPD.ComponentAmount <> 0

	Set @varLogMsg = @varLogMsg + ' - ' + Convert (Varchar,@@RowCount)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

End Try
 
Begin Catch
 
	--Get the SP Name 
	SELECT @varSPName = OBJECT_NAME(@@PROCID) 
 
	-- Store the Error Message in the var 
	Select @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar) 

	--This will Raise the Error with the SP Name :: Error Message Set Above 
	Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'') 

	/************************************************************************* 
	Log Error and Conclude Job Logging to mapDataProcessorMonitor 
	*************************************************************************/ 
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0 

	RaisError (@varMessage, 16, 1) 

End Catch
End

go
dba.stagetodbo
go
