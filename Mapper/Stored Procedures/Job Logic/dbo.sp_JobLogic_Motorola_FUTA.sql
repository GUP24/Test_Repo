Create Procedure stage.sp_JobLogic_Motorola_FUTA (
		@intClientID		as int,
		@intJobID			as int,
		@intSystemID		as int,
		@intJobRunLogID		as int,
		@intTestMode		as int,
		@intAuditMode		as int,
		@intTrackChanges	as int)

As

/******************************************************************
Purpose :

Returns :   None

Authors :	Sean Macklin 08-Aug-2014

History:	QC# 194234 - Initial

Notes:

*******************************************************************/
Begin
	Declare @intError		Int
	Declare @varMessage		VarChar(255)
	Declare @varSPName		VarChar(50)
	Declare @varStoredProc	VarChar(200)
	Declare @varLogMsg		VarChar(500)
	Declare @vcRegValue		VarChar(255)
	Declare @runDate		DateTime
	Declare @dtStartDate	DateTime
	Declare @dtEndDate		DateTime
	Declare @sStartDate		VarChar (8)
	Declare @sEndDate		VarChar (8)

	
	/*
		DECLARE @intClientID  int = 20001
		DECLARE @intJobID   int = 3213
		DECLARE @intJobRunLogID  int = -1
		DECLARE @intTestMode  int = 1
		DECLARE @intAuditMode  int = 0
		DECLARE @intTrackChanges int = 0
		DECLARE @intSystemID int = 0
		
		EXEC sp_JobLogic_Pilgrims_P01 @intClientID, @intJobID, @intSystemID, @intJobRunLogID, @intTestMode, @intAuditMode, @intTrackChanges
	*/
	Begin Try

		Set @varSPName = 'sp_JobLogic_Motorola_FUTA'

		/******************************************************************
		Set Run Date
		*******************************************************************/
		Set @varLogMsg = 'Set Start and End Date'

		Exec sp_mapGetDBRegValue 
			@intClientID,
			@intJobID,
			'JobRunDate',
			@vcRegValue OUTPUT

		If @vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0
		Begin
			Set @runDate = GetDate()
		End
		Else
		Begin
			Set @runDate = CONVERT(datetime, @vcRegValue)
		End

		Set @dtStartDate = DateAdd (Month, DateDiff(Month, 0, @runDate) - 1,0)
		Set @dtEndDate = DateAdd(Month, DateDiff(Month, 0, @runDate),0)
		Set @dtEndDate = DateAdd(ms, -2, @dtEndDate)

		Set @sStartDate	= Convert (VarChar,@dtStartDate,112)
		Set @sEndDate = Convert (VarChar,@dtEndDate,112)

		Set @vcRegValue = NULL

		Set @varLogMsg = @varLogMsg + ' ' + @sStartDate + ' - ' + @sEndDate
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
      
		/*************************************************************************
		 Build Amounts Temp Table
		*************************************************************************/
		Set @varLogMsg = 'Build Amounts Temp Table'

		Select
			CP.ClaimID,
			CP.ClaimPaymentID,
			Sum (Case
				When COMPRef.ComponentCode <> 'Ovpr'
					And (  COMPRef.BasicBenefitIndicatorCode = 'Y'
						Or COMPRef.ComponentCode In ('Bb','Pbb','Rbb','Rhbbb','Mpbb','Stdsib')
						Or COMPRef.ComponentCategoryCode In ('Off','Red','Add','Ben','Min')) Then CPD.ComponentAmount
				Else 0
			End * Case When ClaimPaymentStatusCode In ('Rcom','Radv','Rpnd','Spnd','Scom') Then -1 Else 1 End) As TaxableBenefitAmount
		Into #TmpAmount
		From DataIOClaimPayment CP
		Inner Join DataIOClaimPaymentDetail CPD
			On CPD.mapJobID = CP.mapJobID
			And CPD.ClaimID = CP.ClaimID
			And CPD.ClaimPaymentID = CP.ClaimPaymentId
		Inner Join basComponentRefTable COMPRef
			On  CP.mapJobID = COMPRef .mapJobID
			And CPD.ComponentCode = COMPRef.ComponentCode
		Inner Join DataIOClaimPaymentStatus CPS
			On	CPS.mapJobID = CP.mapJobID
			And CPS.ClaimID = CP.ClaimID
			And CPS.ClaimPaymentID = CP.ClaimPaymentID
		Where CP.mapJobID = @intJobID
					And Convert (VarChar,CP.ClaimPaymentRecordCreateTimestamp,112) >= @sStartDate
					And Convert (VarChar,CP.ClaimPaymentRecordCreateTimestamp,112) <= @sEndDate
		Group By
			CP.ClaimID,
			CP.ClaimPaymentID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		 Detail Record Mapping - 1
		*************************************************************************/
		Set @varLogMsg = 'Detail Record Mapping - 1'

		Insert Into DataIOGenericBAS (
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
			Field8)
		 Select Distinct
			@intJobID,																		-- mapJobID
			@intJobRunLogID,																-- mapJobRunLogID
			0,																				-- mapDirectionFlag
			@intSystemID,																	-- mapSystemID
			@intClientID,																	-- mapClientID
			'D',																			-- mapRecordType
			Null,																			-- mapActionCode
			Null,																			-- mapErrorCode
			C.ClaimID,																		-- KeyField1
			CP.ClaimPaymentID,																-- KeyField2
			C.ClaimID,																		-- KeyField3
			RTrim(ME.NameLast) + ', ' + RTrim(ME.NameFirst),								-- Claimant Name
			C.ClaimId,																		-- Claim Number
			IA.PolicyId,																	-- Policy #
			Replace (Me.SSN,'-',''),														-- SSN
			Null,																			-- Work State
			Case C.AdminAreaCode
				When 'SIS' Then 'STD'
				Else C.AdminAreaCode
			End,																			-- LTD/STD
			Convert (VarChar,CP.ClaimPaymentRecordCreateTimestamp,101),						-- Payment Date
			Amt.TaxableBenefitAmount														-- Sick Pay Subject to FUTA/SUTA
		From DataIOClaim C
		Inner Join DataIOClaimPayment CP
			On	CP.mapJobID = C.mapJobID
			And	CP.ClaimID = C.ClaimID
		Inner Join DataIOClaimPaymentDetail CPD
			On CPD.mapjobid = C.mapJobID
			And CPD.ClaimID = CP.ClaimID
			And CPD.ClaimPaymentID = CP.ClaimPaymentID
			And	CPD.ComponentCode IN ('SSTX','MDTX')
		Left Outer Join #TmpAmount Amt
			On Amt.ClaimID = C.ClaimID
			And Amt.ClaimPaymentID = CP.ClaimPaymentID
		Inner Join DataIOMember ME
			On C.MemberID = ME.MemberID
			And C.mapJobID = ME.mapJobID
		Inner Join DataIOIndividualAgreement IA
			On C.ClaimID = IA.ClaimID
			And C.mapJobID = IA.mapJobID
		Where C.mapJobID = @intJobID
			And Convert (VarChar,CP.ClaimPaymentRecordCreateTimestamp,112) >= @sStartDate
			And Convert (VarChar,CP.ClaimPaymentRecordCreateTimestamp,112) <= @sEndDate

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		 Update Work State
		 (done as a separate step to prevent duplicate TCS records from creating
		 duplicate archive records.
		*************************************************************************/
		Set @varLogMsg = 'Update Work State'

		Update D
			Set Field5 = TCS.WorkLocationJurisdictionCode
		From DataIOGenericBAS D
		Inner Join tcsIndividualInfo TCS
			On TCS.mapJobId = D.mapJobId
			And TCS.TaxPayerId = D.Field4
		Where D.mapJobID = @intJobID

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
	End Try

	Begin Catch
		--Get the SP Name
		Select @varSPName = OBJECT_NAME(@@PROCID)

		--This will Raise the Error with the SP Name :: Error Message Set Above
		SET @varMessage = @varSPName + ' :: ' + ERROR_MESSAGE()

		/*************************************************************************
		 Log Error and Conclude Job Logging to mapDataProcessorMonitor
		*************************************************************************/
		EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0

		RAISERROR(@varMessage, 16, 1)
	End Catch

End