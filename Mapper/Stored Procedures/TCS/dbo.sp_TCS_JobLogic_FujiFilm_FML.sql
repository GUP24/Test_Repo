Create Procedure stage.sp_TCS_JobLogic_FujiFilm_FML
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
	Purpose	:	This Proc will run job-specific logic for Fuji Film FML

	Inputs	:	ClientID
				JobID
				TestMode
				AuditMode
				TrackChanges
			
	Returns	:	None

	Authors	:	Gopala	1-Oct-2018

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

		Set 	@intClientID		= 22018
		SET		@intJobID 			= 5201
		SET		@intJobRunLogID		= -1
		SET		@intTestMode 		= 1
		SET		@intAuditMode		= 0
		SET		@intTrackChanges	= 0
		Set		@intSystemID		= 3
	*/


	Set @varStoredProc = (Select Name From SysObjects Where ID = @@PROCID) 

	Begin Try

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

		/******************************************************************
		 Header Record Mapping
		*******************************************************************/
		Set @varLogMsg = 'Header Record Mapping'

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
			Field2)
		Select Distinct
			@intJobID,																	-- mapJobID
			@intJobRunLogID,															-- mapJobRunLogID
			0,																			-- mapDirectionFlag
			@intSystemID,																-- mapSystemID
			@intClientID,																-- mapClientID
			'HD',																		-- mapRecordType
			NULL,																		-- mapActionCode
			NULL,																		-- mapErrorCode
			'H',																		-- KeyField1
			'H',																		-- KeyField2
			'H',																		-- KeyField3
			'H',																		-- Record Type
			Replace (Convert (VarChar,GetDate(),101),'/','')							-- Create Date

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Detail Record Mapping - Build Approved Leave List
		*******************************************************************/
		Set @varLogMsg = 'Build Approved Leave List'

		Select Distinct
			LPPS.EventID,
			LPPS.PeriodID,
			Min(L.PeriodTypeCode) as PeriodTypeCode,
			SubString (Max (Right ('0000' + Cast (LPPS.PeriodID As VarChar(3)),4) + Case LPPS.ProtectionStatusDescription
			When 'Approved' Then '6'+'Approved'
			When 'APPROVED-NON COUNT' Then '5Approved'
			When 'Pending' Then '4'+'Pending'
			When 'Cancelled' Then '3'+'Cancelled'
			When 'Denied' Then '2'+'Denied'
			When 'Cancelled-Error' Then '1Cancelled'
			Else '4Pending' End),6,25) As LeaveStatus,
			L.BeginDate,
			L.EndDate,
			0 As CurrentLeave,
			0 As EarliestLeave,
			0 As EarliestReduced
		Into #TmpLeaveStatus
		From DataIOFMLLeaveProtectionStatus LPPS
		Inner Join DataIOFMLLeave L
			On	L.mapJobId = LPPS.mapJobId
			And L.EventID = LPPS.EventID
			And L.PeriodID = LPPS.PeriodID
			And L.mapErrorCode Is Null
		Where LPPS.mapJobID = @intJobID
		Group By
			LPPS.EventID,
			LPPS.PeriodID,
			L.BeginDate,
			L.EndDate

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/***************************************************
		Create Report Reason Lookup Table
		***************************************************/
		Set @varLogMsg = 'Create Report Reason Lookup Table'

		Declare @ReportReasonList Table (	EventId Int,
											PeriodId Int,
											ReportReason VarChar(20),
											Priority Int)

		Insert Into @ReportReasonList
		Select Distinct
			AH.EventID,
			AH.PeriodID,
			RefReason.OCIReason,
			RefReason.Priority
		From DataIOFMLActionHistory AH
		Inner Join FMLOCIRefReportReason RefReason
			On AH.LeaveActionID = RefReason.FMLLeaveActionID
		Where	AH.mapJobID = @intJobID
			And AH.PeriodID Is Not Null

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/***************************************************
		Create Status Reason Lookup Table
		***************************************************/
		Set @varLogMsg = 'Create Status Reason Lookup Table'

		Declare @StatusReasonList Table (	EventId Int,
											PeriodId Int,
											Status VarChar(80),
											StatusReason VarChar(50))

		Insert Into @StatusReasonList
		Select Distinct
			LPPS.EventID,
			LPPS.PeriodID,
			Case LPPS.ProtectionStatusDescription
			When 'Approved' Then LPPS.ProtectionStatusDescription
			When 'APPROVED-NON COUNT' Then 'Approved'
			When 'Pending' Then LPPS.ProtectionStatusDescription
			When 'Cancelled' Then LPPS.ProtectionStatusDescription
			When 'Denied' Then LPPS.ProtectionStatusDescription
			When 'Cancelled-Error' Then 'Cancelled'
			Else 'Pending'
			End As LeaveStatus,
			PSR.LongDescription
		From DataIOFMLLeaveProtectionStatus LPPS
		Inner Join DataIOFMLLeave L
			On	L.mapJobId = LPPS.mapJobId
			And L.EventID = LPPS.EventID
			And L.PeriodID = LPPS.PeriodID
			And L.mapErrorCode Is Null
		Left Outer Join DataIOFMLRefProtectionStatusReason PSR
			On	PSR.mapJobID = LPPS.mapJobId
			And PSR.ID = LPPS.ProtectionStatusReasonID
		Where LPPS.mapJobID = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/***************************************************
		Create Protections - Lookup Table
		***************************************************/
		Set @varLogMsg = 'Create Protections - Lookup Table'

		Declare @ProtectionsList Table (	EventId Int,
											PeriodId Int,
											Status VarChar(80),
											Description VarChar(20))

		Insert Into @ProtectionsList
		Select Distinct
			LPPS.EventID,
			LPPS.PeriodID,
			Case LPPS.ProtectionStatusDescription
				When 'Approved' Then LPPS.ProtectionStatusDescription
				When 'APPROVED-NON COUNT' Then 'Approved'
				When 'Pending' Then LPPS.ProtectionStatusDescription
				When 'Cancelled' Then LPPS.ProtectionStatusDescription
				When 'Denied' Then LPPS.ProtectionStatusDescription
				When 'Cancelled-Error' Then 'Cancelled'
				Else 'Pending'
			End As LeaveStatus,
			LPT.ShortDescription
		From DataIOFMLLeaveProtectionStatus LPPS
		Inner Join DataIOFMLLeave L
			On	L.mapJobId = LPPS.mapJobId
			And L.EventID = LPPS.EventID
			And L.PeriodID = LPPS.PeriodID
			And L.mapErrorCode Is Null
		Left Outer Join DataIOFMLRefLeaveProtectionType LPT
			On	LPT.mapJobID = LPPS.mapJobId
			And LPT.ProtectionTypeID = LPPS.ProtectionTypeID
		Where	LPPS.mapJobID = @intJobID
			And LPPS.ProtectionStatusDescription <> 'Denied'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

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
			Field22,
			Field23)
		Select Distinct
			@intJobID,				-- mapJobID
			@intJobRunLogID,			-- mapJobRunLogID
			0,					-- mapDirectionFlag
			@intSystemID,				-- mapSystemID
			@intClientID,				-- mapClientID
			'DT',					-- mapRecordType
			NULL,					-- mapActionCode
			NULL,					-- mapErrorCode
			Ev.EventID,				-- KeyField1
			Lv.PeriodID,				-- KeyField2
			IsNull (			Convert (VarChar, LIA.BeginDate, 101)
				+ ','
				+ SubString (Convert (VarChar, LIA.BeginDate , 109),13,8) 
				+ ' '
				+ Right (Convert (VarChar, LIA.BeginDate , 109),2)
				+ '-'
				+ SubString (Convert (VarChar, LIA.EndDate , 109),13,8) 
				+ ' '
				+ Right (Convert (VarChar, LIA.EndDate , 109),2)
				+ ';'
				+ Cast (LIA.HoursAbsentQuantity As VarChar(10)),Lv.PeriodID),			-- KeyField3
			'D',					-- Record Type (Field1)
			Convert (VarChar,Getdate(),101),		-- Date of Report (Field2)
			Right ('0000000000' + Cast (Ev.EventId As VarChar),10) + '-' + Right ('00' + Cast (Lv.PeriodId As VarChar),2),	-- Leave Number (Field3)
			Stuff((	Select ( ',' + RL.ReportReason)
					From @ReportReasonList RL
					Where	RL.EventID= LV.EventID
						And RL.PeriodId= LV.PeriodID
					Order By RL.Priority
					For XML Path ('')) ,1,1,''),					-- Report Reason (Field4)
			RTRIM(Emp.LastName),								-- Last name (Field5)
			RTRIM(Emp.FirstName),								-- First Name (Field6)
			CASE
			WHEN LEN(TaxPayerID) = 7 THEN '00'+SUBSTRING(TaxPayerID, 1, 3) + '-' + SUBSTRING(TaxPayerID, 4, 2) + '-' + SUBSTRING(TaxPayerID, 6,4) 
							 WHEN LEN(TaxPayerID) = 8 THEN '0'+SUBSTRING(TaxPayerID, 1, 3) + '-' + SUBSTRING(TaxPayerID, 4, 2) + '-' + SUBSTRING(TaxPayerID, 6,4)
							 ELSE SUBSTRING(TaxPayerID, 1, 3) + '-' + SUBSTRING(TaxPayerID, 4, 2) + '-' + SUBSTRING(TaxPayerID, 6,4) 
			END,												-- SSN (Field7)

			Convert (Char(10),Cast (Ev.RequestDate As DateTime),101),			-- Leave Requested Date (Field8)
			convert(varchar(20),cast(dateofbirth as date),101), 				-- Date of Birth (Field9)
			Gender,										-- Gender (Field10)
			RSN.LongDescription,								-- Reason (Field11)
			Case Lv.PeriodTypeCode
				When 'Int' Then 'Intermittent'
				When 'Red' Then 'Reduced'
				When 'Full' Then 'Full'
				Else Lv.PeriodTypeCode
			End,										-- Type (Field12)
			Right('000000' + RTrim(Cast(IsNull(Round(Lv.HoursPerWeekScheduledOffQuantity * 100.00,0),'000000') As Decimal(10,0))), 6),	-- Reduced Schedule Hours (Field13)
			rtrim(CL.LongDescription),															-- Classification (Field14)
			Convert (Char(10),Cast (Lv.BeginDate As DateTime),101),						-- Start Date (Field15)
			Convert (Char(10),Cast (Lv.EndDate As DateTime),101),						-- End Date (Field16)
			Convert (Char(10),Cast (Ev.RTWDate As DateTime),101),						-- Return to Work Date (Field17)
			Case Ev.RTWDateTypeCode
				When 'P' Then 'Projected'
				When 'V' Then 'Verified'
				When 'C' Then 'Confirmed'
			End,									-- Return to Work Status (Field18)
			CASE Ev.OpenLeaveIndicatorCode
				WHEN 'O' THEN 'OP'
				WHEN 'C' THEN 'CL'
				ELSE NULL
			END,									--Leave Event Status (Field19)
			TLS.LeaveStatus,							-- Status (Field20)
			left(Stuff((Select Distinct ( ',' + LST.StatusReason)
					From @StatusReasonList LST
					Where	LST.EventID= LV.EventID
						And	LST.PeriodId= LV.PeriodID
						And	LST.Status = TLS.LeaveStatus
					For XML Path('')),1,1,''),100),			-- Status Reason (Field21)
			left(Stuff(( Select ( ',' + PL.Description)
					From @ProtectionsList PL
					Where	PL.EventID= LV.EventID
						And PL.PeriodId= LV.PeriodID
						And PL.Status = TLS.LeaveStatus
					Order By PL.Description
					For XML Path (''),TYPE).value('.','NVARCHAR(100)') ,1,1,''),100),  -- Protections (Field22)
			Convert (VarChar, LIA.BeginDate, 101)
				+ ','
				+ SubString (Convert (VarChar, LIA.BeginDate , 109),13,8) 
				+ ' '
				+ Right (Convert (VarChar, LIA.BeginDate , 109),2)
				+ '-'
				+ SubString (Convert (VarChar, LIA.EndDate , 109),13,8) 
				+ ' '
				+ Right (Convert (VarChar, LIA.EndDate , 109),2)
				+ ';'
				+ Cast (LIA.HoursAbsentQuantity As VarChar(10))	-- Intermittent Hours (Field23)
			
		From DataIOFMLEvent Ev
		Inner Join DataIOFMLLeave Lv
			On Lv.mapJobId =Ev.mapJobId
			And Lv.EventId = Ev.EventId
		Inner Join DataIOFMLEmployee Emp
				On	Ev.mapJobID = Emp.mapJobID
				And Ev.EmployeePartyID = Emp.PartyId
		Inner Join #TmpLeaveStatus TLS
				On	TLS.EventID = Lv.EventID
				and TLS.PeriodID = Lv.PeriodID
		Left Outer Join DataIOFMLRefReasonForLeave RSN
			On	RSN.ID = Ev.ReasonForLeaveID
			And	RSN.mapJobID = Ev.mapJobId
		Left Outer Join DataIOFMLRefLeaveClassification CL
			On	CL.mapJobId = Ev.mapJobId
			And CL.ClassificationID = Lv.ClassificationID
		Left Join DataIOFMLLeaveIntermittentAbsence LIA
			On	LIA.mapJobID = Lv.mapJobID
			And	LIA.EventID = Lv.EventID
			And     LIA.PeriodID = Lv.PeriodID
		Where Ev.mapJobId = @intJobId

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


		/******************************************************************
		 Update Date to remove 12/31/3000
		*******************************************************************/
		Set @varLogMsg = 'Date formatting - Replace year 3000 dates with Nulls'

		UPDATE FMLA
		SET FMLA.Field15 = 
		           CASE WHEN FMLA.Field15 like '%3000%' THEN NULL ELSE FMLA.Field15 END,        --DATEPART(Year, FMLA.Field16) = 3000 THEN NULL ELSE FMLA.Field16 END,
		    FMLA.Field16 = 
		           CASE WHEN FMLA.Field16 like '%3000%' THEN NULL ELSE FMLA.Field16 END,
		    FMLA.Field17 = 
		           CASE WHEN FMLA.Field17 like '%3000%' THEN NULL ELSE FMLA.Field17 END
		From DataIOGenericFMLA FMLA
		Where FMLA.mapJobID = @intJobID 
		AND (FMLA.Field15 like '%3000%' OR FMLA.Field16 like '%3000%' OR FMLA.Field17 like '%3000%')

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		 Trailer Record Mapping
		*******************************************************************/
		Set @varLogMsg = 'Trailer Record Mapping'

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
			Field2)
		Select Distinct
			@intJobID,																	-- mapJobID
			@intJobRunLogID,															-- mapJobRunLogID
			0,																			-- mapDirectionFlag
			@intSystemID,																-- mapSystemID
			@intClientID,																-- mapClientID
			'TR',																		-- mapRecordType
			NULL,																		-- mapActionCode
			NULL,																		-- mapErrorCode
			'T',																		-- KeyField1
			'T',																		-- KeyField2
			'T',																		-- KeyField3
			'T',																		-- Record Type
			Count (*)																	-- Record Count
		From DataIOGenericFMLA
		Where mapJobID = @intJobID
			And mapRecordType = 'DT'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	End Try

	Begin Catch
	   --Get the SP Name from the SysObjects Table
	   SELECT @varSPName = Name FROM SysObjects WHERE ID = @@PROCID

	   -- Store the Error Message in the var
	   SELECT @varMessage = ERROR_MESSAGE()

	   --This will Raise the Error with the SP Name :: Error Message Set Above
	   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	   /*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
		*************************************************************************/
	   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0

	   RAISERROR(@varMessage, 16, 1)
	End Catch

End

go
dba.stagetodbo
go
