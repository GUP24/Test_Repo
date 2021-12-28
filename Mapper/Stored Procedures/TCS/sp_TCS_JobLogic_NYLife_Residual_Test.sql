Create Procedure [STAGE].sp_TCS_JobLogic_NYLife_Residual_Test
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
This Procedure will run job specific logic for the New York Life Residual Feed

Inputs : ClientID
		JobID 
		TestMode 
		AuditMode 
		TrackChanges 

Returns : None

Authors : Sean Macklin 26-Mar-2013

History:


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
	SET @intJobID = 2906
	SET @intJobRunLogID = -1
	SET @intTestMode = 0
	SET @intAuditMode = 0
	SET @intTrackChanges = 1
*/ 
 
Set @varStoredProc = 'sp_TCS_JobLogic_NYLife_Residual' 

Set Dateformat MDY 
 
Begin Try 

	/****************************************************************** 
	 Set Run Date 
	*******************************************************************/ 
	SET @varLogMsg = 'Set Run Date' 
	 
	EXEC sp_mapGetDBRegValue @intClientID, 
	 @intJobID, 
	 'JobRunDate', 
	 @vcRegValue OUTPUT 
	 
	IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0) 
	BEGIN 
	 SET @dteRunDate = getdate()
	END 
	ELSE 
	BEGIN 
	 SET @dteRunDate = CONVERT(datetime, @vcRegValue) 
	END 

Set @dteRunDate = '2013-08-22'

	Select	@dteStartDate = DateAdd (dd,-7,@dteRunDate),
			@dteEndDate = DateAdd (dd,-1,@dteRunDate)
	 
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
	 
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
		'H',												--MapRecordType
		'H',												--KeyField1 
		'H',												--KeyField2 
		'H',												--KeyField3 
		'H',												--FIELD1 
		REPLACE(CONVERT(VARCHAR(20),GETDATE(),101),'/',''),	--FIELD2 
		'Unum',										--FIELD3 
		'Residual'
--		NULL												--FIELD4 

	Set @varLogMsg = @varLogMsg + ' - ' + Convert (Varchar,@@RowCount)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
	 
	/****************************************************************** 
	Create Leave Summary
	*******************************************************************/ 
	Set @varLogMsg = 'Create Leave Summary'

	Declare
		@EventID		Int,
		@PeriodID		Int,
		@BeginDate		Datetime,
		@EndDate		DateTime,
		@LeaveMinutes	Int,
		@EventIDBreak	Int,
		@BeginDateBreak	Datetime,
		@SumMinutes		Int


	Create Table #SumHours (
		mapJobId		Int,
		EventID			Int,
		PeriodId		Int,
		BeginDate		Datetime,
		EndDate			DateTime,
		LeaveMinutes	Int
	)

	Declare HoursCursor Cursor For
	Select Distinct
			L.EventID,
			L.PeriodId,
			l.BeginDate,
			l.EndDate,
			DateDiff(Minute,l.BeginDate,l.EndDate)
	From DataIOFMLLeaveIntermittentAbsence L
		Inner Join DataIOFMLEventSTDClaim STD
			On	STD.mapJobID = L.mapJobID
			And	STD.EventID = L.EventId
		Inner Join (Select
							PYE.ClaimId,
							PYE.BeginDate,
							PYE.EndDate,
							ROUND(100/(STD.PlanEarningsAmount/PYE.ComponentAmount),0)/100 AS AdviceToPayServiceBenefitPercent
						From DataIOComponentPayee PYE                               
						Left Outer Join DataIOSTDClaimCoverage STD
						On	STD.ClaimId = PYE.ClaimId
						And	STD.mapJobId=PYE.mapJobID                              
						Where
								PYE.mapjobid = @intjobid
							And PYE.componentcode in ('RBB','PBB')
						Union
						Select
							PYE.ClaimId,
							PYE.BeginDate,
							PYE.EndDate,
							ROUND(100/(STD.PlanEarningsAmount/PYE.ComponentAmount),0)/100 AS AdviceToPayServiceBenefitPercent
						From DataIOComponentPayeeHST PYE
						Left Outer Join DataIOSTDClaimCoverage STD
						On	STD.ClaimId = PYE.ClaimId
						And	STD.mapJobId=PYE.mapJobID
						Where
								PYE.mapjobid = @intjobid
							And PYE.componentcode in ('RBB','PBB')) CPO
			On	CPO.ClaimId = STD.ClaimId
			And CPO.BeginDate <= L.BeginDate
			And CPO.EndDate >= L.BeginDate
		Where	L.mapJobID = @intjobid
		Order By
			L.EventID,
			l.BeginDate
		
	Open HoursCursor;

	Fetch Next From HoursCursor 
	Into
		@EventID,
		@PeriodId,
		@BeginDate,
		@EndDate,
		@LeaveMinutes

	Set	@EventIDBreak = -1

	While @@FETCH_STATUS = 0
	Begin

		if @BeginDateBreak Is Null
		Begin
			Set	@BeginDateBreak	= @BeginDate
		End
		if @EventIDBreak <> @EventId
		Begin
			Set	@EventIDBreak = @EventId
			Set	@BeginDateBreak	= @BeginDate
			Set @SumMinutes = 0
		End
		Set @SumMinutes = @SumMinutes + @LeaveMinutes

		if @SumMinutes >= 450
		Begin
			Insert Into #SumHours (mapJobId, EventID, PeriodId, BeginDate, EndDate, LeaveMinutes)
			Select @intjobid, @EventIDBreak, @PeriodId, @BeginDateBreak, @EndDate, 450
			if @SumMinutes > 450
			Begin
				Set @BeginDateBreak = Null
				Set @SumMinutes = @SumMinutes - 450
			End
			Else
			Begin
				Set @BeginDateBreak = Null
				Set @SumMinutes = 0
			End
		End

		Fetch Next From HoursCursor 
		Into
			@EventID,
			@PeriodId,
			@BeginDate,
			@EndDate,
			@LeaveMinutes

	End
	Close HoursCursor;
	DeAllocate HoursCursor;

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
		Field9) 
	Select Distinct
		GetDate(),
		@intJobID,
		@intJobRunLogID,
		'0',
		@intSystemID,
		@intClientID,
		'D',
		L.EventID,																			-- KeyField1
		Case
			When Convert (VarChar(20),Cast (Lv.BeginDate As DateTime),112) < 20130101
				And CL.FMLACoverageIndicatorCode = 'Y'
				And RL.ShortDescription <> 'MATERNITY' Then '01'
			When Convert (VarChar(20),Cast (Lv.BeginDate As DateTime),112) < 20130101
				And RL.ShortDescription = 'MATERNITY' Then '02'
			When Convert (VarChar(20),Cast (Lv.BeginDate As DateTime),112) < 20130101
				And CL.FMLACoverageIndicatorCode <> 'Y'
				And RL.ShortDescription <> 'MATERNITY' Then '03'
			When Convert (VarChar(20),Cast (Lv.BeginDate As DateTime),112) >= 20130101
				And CL.FMLACoverageIndicatorCode = 'Y'
				And IsNull (AdvicetoPayServiceBenefitPercent,0) = 1.00
				And RL.ShortDescription <> 'MATERNITY' Then '06'
			When Convert (VarChar(20),Cast (Lv.BeginDate As DateTime),112) >= 20130101
				And CL.FMLACoverageIndicatorCode = 'Y'
				And IsNull (AdvicetoPayServiceBenefitPercent,0) = 1.00
				And RL.ShortDescription = 'MATERNITY' Then '07'
			When Convert (VarChar(20),Cast (Lv.BeginDate As DateTime),112) >= 20130101
				And CL.FMLACoverageIndicatorCode <> 'Y'
				And IsNull (AdvicetoPayServiceBenefitPercent,0) = 1.00
				And RL.ShortDescription <> 'MATERNITY' Then '08'
			When Convert (VarChar(20),Cast (Lv.BeginDate As DateTime),112) >= 20130101
				And CL.FMLACoverageIndicatorCode = 'Y'
				And IsNull (AdvicetoPayServiceBenefitPercent,0) = 0.75
				And RL.ShortDescription <> 'MATERNITY' Then '09'
			When Convert (VarChar(20),Cast (Lv.BeginDate As DateTime),112) >= 20130101
				And IsNull (AdvicetoPayServiceBenefitPercent,0) = 0.75
				And RL.ShortDescription = 'MATERNITY' Then '10'
			When Convert (VarChar(20),Cast (Lv.BeginDate As DateTime),112) >= 20130101
				And CL.FMLACoverageIndicatorCode <> 'Y'
				And IsNull (AdvicetoPayServiceBenefitPercent,0) = 0.75
				And RL.ShortDescription <> 'MATERNITY' Then '11'
			When Convert (VarChar(20),Cast (Lv.BeginDate As DateTime),112) >= 20130101
				And ia.PayGroupID = '001' tHEN '05'
		End,																				-- KeyField2
		Replace (Convert (VarChar(20),L.BeginDate,101),'/',''),								-- KeyField3
		'D',																				-- RecordType
		'000000000',																		-- Filler
		Left (TCSInd.EmployeeID,8),															-- EmployeeId
		Emp.LastName,																		-- LastName
		Emp.FirstName,																		-- FirstName
		'ZG',																				-- ActionType
		Case
			When Convert (VarChar(20),Cast (Lv.BeginDate As DateTime),112) < 20130101
				And CL.FMLACoverageIndicatorCode = 'Y'
				And RL.ShortDescription <> 'MATERNITY' Then '01'
			When Convert (VarChar(20),Cast (Lv.BeginDate As DateTime),112) < 20130101
				And RL.ShortDescription = 'MATERNITY' Then '02'
			When Convert (VarChar(20),Cast (Lv.BeginDate As DateTime),112) < 20130101
				And CL.FMLACoverageIndicatorCode <> 'Y'
				And RL.ShortDescription <> 'MATERNITY' Then '03'
			When Convert (VarChar(20),Cast (Lv.BeginDate As DateTime),112) >= 20130101
				And CL.FMLACoverageIndicatorCode = 'Y'
				And IsNull (AdvicetoPayServiceBenefitPercent,0) = 1.00
				And RL.ShortDescription <> 'MATERNITY' Then '06'
			When Convert (VarChar(20),Cast (Lv.BeginDate As DateTime),112) >= 20130101
				And CL.FMLACoverageIndicatorCode = 'Y'
				And IsNull (AdvicetoPayServiceBenefitPercent,0) = 1.00
				And RL.ShortDescription = 'MATERNITY' Then '07'
			When Convert (VarChar(20),Cast (Lv.BeginDate As DateTime),112) >= 20130101
				And CL.FMLACoverageIndicatorCode <> 'Y'
				And IsNull (AdvicetoPayServiceBenefitPercent,0) = 1.00
				And RL.ShortDescription <> 'MATERNITY' Then '08'
			When Convert (VarChar(20),Cast (Lv.BeginDate As DateTime),112) >= 20130101
				And CL.FMLACoverageIndicatorCode = 'Y'
				And IsNull (AdvicetoPayServiceBenefitPercent,0) = 0.75
				And RL.ShortDescription <> 'MATERNITY' Then '09'
			When Convert (VarChar(20),Cast (Lv.BeginDate As DateTime),112) >= 20130101
				And IsNull (AdvicetoPayServiceBenefitPercent,0) = 0.75
				And RL.ShortDescription = 'MATERNITY' Then '10'
			When Convert (VarChar(20),Cast (Lv.BeginDate As DateTime),112) >= 20130101
				And CL.FMLACoverageIndicatorCode <> 'Y'
				And IsNull (AdvicetoPayServiceBenefitPercent,0) = 0.75
				And RL.ShortDescription <> 'MATERNITY' Then '11'
			When Convert (VarChar(20),Cast (Lv.BeginDate As DateTime),112) >= 20130101
				And ia.PayGroupID = '001' tHEN '05'
		End,																				-- ReasonForAction,
		Replace (Convert (VarChar(20),L.EndDate,101),'/',''),								-- BeginDate
		Replace (Convert (VarChar(20),L.EndDate,101),'/','')								-- EndDate
From #SumHours L
	Inner Join DataIOFMLEvent Ev
		On Ev.mapJobId = L.mapJobId
		And Ev.EventId = L.EventId
	Inner Join DataIOFMLLeave Lv
		On Lv.mapJobId = L.mapJobId
		And Lv.EventId = L.EventId
		And LV.PeriodID = L.PeriodID
		And Lv.CurrentStatus <> 'Cancelled'
	Inner Join DataIOFMLEmployee Emp
		On	Ev.mapJobID = Emp.mapJobID
		And Ev.EmployeePartyID = Emp.PartyId
	Inner Join DataIOTCSDemo TCSInd 
		On	Emp.TaxPayerID = TCSInd.EmployeeTaxPayerID 
		And	L.mapJobID = TCSInd.mapJobID 
	Inner Join DataIOFMLRefLeaveClassification CL
		On	CL.mapJobId = Ev.mapJobId
		And CL.ClassificationID = Lv.ClassificationID
	Inner Join FMLRefReasonForLeave RL 
		On	RL.mapJobID = L.mapJobId
		And	RL.ID = Ev.ReasonForLeaveID
	Inner Join DataIOFMLEventSTDClaim STD
		On	STD.mapJobID = L.mapJobID
		And	STD.EventID = L.EventId
	Inner Join DataIOIndividualAgreement IA
		On	IA.mapJobID = L.mapJobID
		And	IA.ClaimID = STD.ClaimID
	Inner Join DataIOClaim CLM
		On	CLM.mapJobID = L.mapJobID
		And	CLM.ClaimID = STD.ClaimID
	Inner Join DataIOClaimStatus CS
		On	CS.mapJobID = L.mapJobID
		And	CS.ClaimID = STD.ClaimID
		And CS.BeginRowDate <= L.BeginDate
		And CS.EndRowDate >= L.BeginDate
		Inner Join (Select
						PYE.ClaimId,
						PYE.BeginDate,
						PYE.EndDate,
						ROUND(100/(STD.PlanEarningsAmount/PYE.ComponentAmount),0)/100 AS AdviceToPayServiceBenefitPercent
					From DataIOComponentPayee PYE                               
					Left Outer Join DataIOSTDClaimCoverage STD
					On	STD.ClaimId = PYE.ClaimId
					And	STD.mapJobId=PYE.mapJobID                              
					Where
							PYE.mapjobid = @intJobID                               
						And PYE.componentcode in ('RBB','PBB')
					Union
					Select
						PYE.ClaimId,
						PYE.BeginDate,
						PYE.EndDate,
						ROUND(100/(STD.PlanEarningsAmount/PYE.ComponentAmount),0)/100 AS AdviceToPayServiceBenefitPercent
					From DataIOComponentPayeeHST PYE
					Left Outer Join DataIOSTDClaimCoverage STD
					On	STD.ClaimId = PYE.ClaimId
					And	STD.mapJobId=PYE.mapJobID
					Where
							PYE.mapjobid = @intJobID
						And PYE.componentcode in ('RBB','PBB')) CPO
		On	CPO.ClaimId = STD.ClaimId
		And CPO.BeginDate <= L.BeginDate
		And CPO.EndDate >= L.BeginDate
	Where	CL.mapJobID = @intJobID 
		And Convert (VarChar,L.BeginDate,112) <= Convert (VarChar,@dteEndDate,112)
		And Convert (VarChar,L.EndDate,112) >= Convert (VarChar,@dteStartDate,112)
		And Convert (VarChar,L.EndDate,112) <= Convert (VarChar,@dteEndDate,112)
		And L.PeriodId = (Select max (L2.PeriodId )
						  From #SumHours L2
						  Where	L2.mapJobID = L.mapJobID 
							And	L2.EventID = L.EventID
							And Convert (VarChar(8),L2.BeginDate,112) = Convert (VarChar(8),L.BeginDate,112))

	Set @varLogMsg = @varLogMsg + ' - ' + Convert (Varchar,@@RowCount)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 


	Delete From DataIOGenericFMLA
	Where	mapJobID = @intJobID 
		And KeyField2 Is Null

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
