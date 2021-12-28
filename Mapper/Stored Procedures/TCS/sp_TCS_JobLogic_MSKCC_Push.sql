--1st Production File – to cover 9/11/2017 – to current for all event status.  Only New leaves with a received on/or after 9/11/2017 then moving forward after the initial file the file will only be from 1/1 – to current.

Create Procedure stage.sp_TCS_JobLogic_MSKCC_Push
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
	Purpose	:	This Proc will run job-specific logic for MSKCC

	Inputs	:	ClientID
				JobID
				TestMode
				AuditMode
				TrackChanges
			
	Returns	:	None

	Authors	:	Sean Macklin	16-Dec-2013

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
	Declare	@sRunDate				VarChar(8)
	Declare	@iRunLogId				Int
	Declare @key					varchar(30)  
	Declare @RecCount				Int;

	/*
		Declare	@intClientID		int
		Declare	@intJobID			int
		Declare	@intJobRunLogID		int
		Declare	@intTestMode		int
		Declare	@intAuditMode		int
		Declare	@intTrackChanges	int

		Set 	@intClientID		= 22043
		SET		@intJobID 			= 2678
		SET		@intJobRunLogID		= -1
		SET		@intTestMode 		= 1
		SET		@intAuditMode		= 0
		SET		@intTrackChanges	= 0
	*/

	Begin Try

		Set @varStoredProc	= OBJECT_NAME(@@PROCID)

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

		Set @runDate =	Case
							When datepart (dw,@runDate) = 2 Then DateAdd (dd,-3,@runDate)
							Else DateAdd (dd,-1,@runDate)
						End

		Set @sRunDate = Convert (VarChar(8),@RunDate,112) 
		Set @vcRegValue = NULL

		Set @varLogMsg = @varLogMsg + ' - ' + @sRunDate
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		 Get the Protection Status for Leaves
		*******************************************************************/
		Set @varLogMsg = 'Get the Protection Status for Leaves'	

		Create Table #ProtectionStatusList (
				EventId INT,
				PeriodId INT,
				StatusReason VARCHAR(100))

		Insert Into #ProtectionStatusList
		Select EventID,PeriodId,StatusReason From
		(Select Distinct
			LPS.EventID AS EventID,
			LPS.PeriodID AS PeriodID,
			IsNull (REF.[LeaveStatusReason],STRSN.ShortDescription) as StatusReason ,
			ROW_NUMBER() OVER (PARTITION BY LPS.EventID, LPS.PeriodID ORDER BY REF.[Priority]) AS Priority
		From DataIOFMLEvent EV
		Inner Join DataIOFMLLeave LVE
			On	EV.EventID = LVE.EventID
			And	EV.mapJobID = LVE.mapJobID
		Inner Join DataIOFMLLeaveProtectionStatus LPS
			On	LPS.EventId = LVE.EventId
			And LPS.PeriodID = LVE.PeriodID
			And	Replace (LPS.ProtectionStatusDescription,'-NON COUNT','') = LVE.CurrentStatus
			And	LPS.mapJobID = LVE.mapJobID
		Inner Join DataIOFMLEventProtectionEligibility ELIG
			On	LPS.ProtectionTypeID = ELIG.ProtectionTypeID
			And	ELIG.mapJobID = LVE.mapJobID
			And	ELIG.EventId=LPS.EventID
		Inner Join DataIOFMLRefProtectionStatusReason STRSN
			On	LPS.ProtectionStatusReasonID = STRSN.ID
			And	STRSN.mapJobID = LPS.mapJobID
		Left Join FMLOCIRefLeaveStatusReason REF
			On	LVE.CurrentStatus= REF.LeaveStatus
			And	STRSN.ShortDescription = REF.LeaveStatusReason
		Where
			EV.mapJobID = @intJobID) As LATEST
		Where LATEST.Priority=1

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

		Create Index TmpIdx On #ProtectionStatusList (EventId Asc, PeriodId Asc)

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		 Write Detail Rcords
		*******************************************************************/
		Set @varLogMsg = 'Write Detail Rcords'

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
			Field50,
			Field51,
			Field52,
			Field53)
		Select Distinct
			@intJobID,																															-- mapJobID
			@intJobRunLogID,																													-- mapJobRunLogID
			0,																																	-- mapDirectionFlag
			@intSystemID,																														-- mapSystemID
			@intClientID,																														-- mapClientID
			'DT',																																-- mapRecordType
			NULL,																																-- mapActionCode
			NULL,																																-- mapErrorCode
			Lv.EventId,																															-- KeyField1
			Lv.PeriodId,																														-- KeyField2
			IsNull (Cast (IA.BeginDate As Varchar) + Cast (IA.EndDate As VarChar) + Cast (IA.HoursAbsentQuantity As Varchar),Lv.EventId),		-- KeyField3
			Emp.LastName,																														-- Last Name
			Emp.FirstName,																														-- First Name
			Rtrim(Ind.EmployeeID),																												-- EEID
			FMLA2.ManagerEmail,																													-- Sup
			Cast (Lv.EventId As VarChar) + '-' + Cast (Lv.PeriodId As Varchar),																	-- Leave Nbr & Period/Claim Nbr
			Case TCS.EarningTypeCode When 'S' Then 'Non-EX' Else 'Ex' End ,																		-- FLSA (Exempt or Non-Exempt)
			CL.LongDescription,																													-- Leave Type
			Lv.CurrentStatus,																													-- Leave Status
			RSN.ShortDescription,																												-- Leave Reason
			Stuff ((Select Distinct
						',' + Replace(STList.StatusReason,'CERT ','CERTIFICATION ')
					From #ProtectionStatusList STList
					Where	STList.EventID = LV.EventID
						And STList.PeriodID  =LV.PeriodID             
					For XML Path ('')),1,1,''),																									 -- Leave Status Reason
			Case Lv.PeriodTypeCode
				When 'INT'Then 'Intermittent' 
				When 'FULL'Then 'Continuous'
				When 'RED' Then 'Reduced'
			End,																																-- Schedule
			M.OCICurrentStatus,																													-- Claim Status
			M.OCIStatusReason,																													-- Claim Status Reason
 			Lv.BeginDate,																														-- Cert Start Date
			Lv.EndDate,																															-- Cert End Date
			Case Ev.RTWDateTypeCode
				When  'P' Then 'Projected'
				When  'V' Then 'Verified '
				When  'C' Then 'Confirmed'
			End,																																-- RTW Status
			Ev.RTWDate,																															-- Estimated RTW 
			Convert (VarChar,IA.BeginDate,101),																									-- Intermittent Date
			IA.HoursAbsentQuantity,																												-- Hours
			Ev.LastWorkDate,																													-- Last Day Worked
			Ev.RequestDate,																														-- Requested Date
			FMLA2.ManagerEmail,																													-- Report 1 Grouping
			R8.ElectronicAddressText,																											-- Report 2 Grouping
			R8.ManagerElectronicAddressText,																									-- Report 3 Email
			R8.DivisionName																														-- Report 3 Grouping
		From DataIOFMLLeave Lv
		Inner Join DataIOFMLEvent Ev
			On	Ev.mapJobId= Lv.mapJobId
			And	Ev.EventId = Lv.EventId
		Inner Join DataIOFMLEmployee Emp
			On	Emp.mapJobID = Lv.mapJobID
			And Emp.PartyID = Ev.EmployeePartyId
		Inner Join DataIOTCSDemo Ind
			On Ind.mapJobID = Lv.mapJobID
			And Ind.EmployeeTaxpayerID = Emp.TaxPayerID
		Inner Join DataIOTCSFMLA2 FMLA2
			On FMLA2.mapJobID = Lv.mapJobID
			And FMLA2.EmployeeID = Ind.EmployeeID
		Inner Join tcsIndividualInfo TCS
			On TCS.mapJobId = Ev.mapJobId
			And TCS.TaxpayerID = Emp.TaxpayerId
			And TCS.BeginRowDate = (Select MAX (BeginRowDate) From tcsIndividualInfo Where mapJobId = Ev.mapJobId And TaxpayerID = Emp.TaxpayerId)
		Left Outer Join DataIOFMLRefLeaveClassification CL
			On	CL.mapJobId = Ev.mapJobId
			And CL.ClassificationID = Lv.ClassificationID
		Left Outer Join DataIOFMLRefReasonForLeave RSN
			On	RSN.ID = Ev.ReasonForLeaveID
			And	RSN.mapJobID = Ev.mapJobId
		Left Outer Join DataIOFMLEventSTDClaim STD
			On STD.mapJobId = Ev.mapJobId
			And STD.EventId = Ev.EventID
			And STD.CreateDate= (Select MAX (CreateDate)
								From DataIOFmlEventSTDClaim STD2
								Where	STD.mapJobID = STD2.mapJobID  
									And STD.EventID = STD2.EventID)
		Left Outer Join DataIOClaimStatus CS
			On	CS.ClaimId = STD.ClaimId
			And	CS.mapJobId = STD.mapJobID   
			And Convert(VarChar, CS.BeginRowDate,112)<= @srundate
			And Convert(VarChar, CS.EndRowDate,112)>= @srundate
			And CS.BeginRowDate = (Select Max (CS2.BeginRowDate) From DataIOClaimStatus CS2	Where CS2.ClaimId = STD.ClaimId And	CS2.mapJobId = STD.mapJobID And Convert(VarChar, CS2.BeginRowDate,112)<= @srundate And Convert(VarChar, CS2.EndRowDate,112)>= @srundate)
		Left Join carOCIBASClaimStatusMapping M                                                                
			On	M.BASEventCode = CS.ClaimStatusEventCode                                                                
			And	M.BASTypeCode = CS.ClaimStatusTypeCode                                                                
			And	M.BASReasonCode = CS.ClaimStatusReasonCode                                         
		Left Join DataIOFMLLeaveIntermittentAbsence IA
			On	IA.mapJobId = Lv.mapJobId
			And	IA.EventId = Lv.EventId
			And IA.PeriodID = Lv.PeriodID
		Left Join dwmapRecord8 R8
			On R8.mapJobId = Lv.mapJobId
			And Ind.EmployeeID = R8.EmployeeIdentifier
		Left Outer Join DataIOClaimantInfo CLI   
			On	STD.ClaimID = CLI.ClaimID   
			And STD.mapJobID = CLI.mapJobID  
		Where Lv.mapjobid = @intJobID 
--1st Production File – to cover 9/11/2017 – to current for all event status.  Only New leaves with a received on/or after 9/11/2017 then moving forward after the initial file the file will only be from 1/1 – to current.
--			And Year (Lv.BeginDate) = Year (GetDate())
			And Cast (Lv.BeginDate As DateTime) >= '2017/09/11'
			And (   (Select Count (*) From DataIOFMLEventSTDClaim STD2 Where STD2.mapJobId = Ev.mapJobId And STD2.EventId = Ev.EventID) <= 1
				 or CS.ClaimStatusTypeCode	<> 'MUERR')
			And (IsNull (CLI.DisabilityCertifyEndDate,'1900-01-01') = (Select Max (IsNull (CLI2.DisabilityCertifyEndDate,'1900-01-01'))
																		From DataIOFMLEventSTDClaim STD2
																		Left Outer Join DataIOClaimantInfo CLI2   
																			On	STD2.ClaimID = CLI2.ClaimID   
																			And STD2.mapJobID = CLI2.mapJobID  
																			Where STD2.mapJobId = Ev.mapJobId
																			And STD2.EventId = Ev.EventID)
 				or STD.EventID Is Null)
		Order By Lv.EventID, Lv.PeriodId

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Update Fields for FileName
		*******************************************************************/
		Set @varLogMsg = 'Update Fields for FileName'

		Update D
			Set Field60 = D2.Field60,
				Field61 = D2.Field61,
				Field62 = D2.Field62
		From DataIOGenericFMLA D
		Inner Join (Select Distinct
						KeyField1,
						KeyField2,
						KeyField3,
						Dense_Rank () Over (Order By Field50 Desc) As Field60,
						Dense_Rank () Over (Order By Field51 Desc) As Field61,
						Dense_Rank () Over (Order By Field52 Desc) As Field62
					From DataIOGenericFMLA
					Where mapJobID = @intJobID
						And mapRecordType = 'DT'
						And mapDirectionFlag = 0
						And mapErrorCode Is Null) D2
			On	D2.KeyField1 = D.KeyField1
			And D2.KeyField2 = D.KeyField2
			And D2.KeyField3 = D.KeyField3
		Where mapJobID = @intJobID
			And mapRecordType = 'DT'
			And mapDirectionFlag = 0
			And mapErrorCode Is Null

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	End Try

	Begin Catch
		 Select @varSPName = OBJECT_NAME(@@PROCID)
		 
		 -- Store the Error Message in the var 
		 Select @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar) 
		 
		 --This will Raise the Error with the SP Name :: Error Message Set Above 
		 Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'') 
		 
		 /************************************************************************* 
		 Log Error and Conclude Job Logging to mapDataProcessorMonitor 
		 *************************************************************************/ 
		 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0,0 
		 
		 RaisError(@varMessage, 16, 1) 
	End Catch

End

go
dba.stagetodbo
go
