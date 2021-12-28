Create Procedure [STAGE].[sp_JobLogic_Charter_FUTA_SUTA] (  
	@intClientID  as int,  
	@intJobID  as int,  
	@intSystemID  as int,  
	@intJobRunLogID  as int,  
	@intTestMode  as int,  
	@intAuditMode  as int,  
	@intTrackChanges as int)  
  
As Begin
  
	/******************************************************************  
	Purpose :  This Proc will run job-specific logic for the Charter FUTA SUTA feed
	  
	Returns : None  
	  
	Authors :	Sean Macklin	30-Jan-2015
				QC #200533
	     
	History :
	  
	Notes :  
	  
	*******************************************************************/  
	  
	Declare @intError  int  
	Declare @varMessage  varchar(255)  
	Declare @varSPName  varchar(50)  
	Declare @varLogMsg  varchar(500)  
	Declare @vcRegValue  VARCHAR(255)  
	  
	Declare @runDate DateTime                                     
	Declare @dtePayrollBeginDate DateTime                                                        
	Declare @dtePayrollEndDate DateTime                                                    

	Begin Try

		Set @varSPName = 'sp_JobLogic_Charter_FUTA_SUTA'

		/******************************************************************
		Set Run Date
		*******************************************************************/
		Set @varLogMsg = 'Set Run Date'

		Exec sp_mapGetDBRegValue @intClientID,
								 @intJobID,
								 'JobRunDate',
								 @vcRegValue Output

		If (@vcRegValue Is Null or IsDate (@vcRegValue) = 0)
		Begin
			Set @runDate = GetDate()
		End
		Else
		Begin
			Set @runDate = Convert (datetime, @vcRegValue)
		End

		Select @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @runDate, 120)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
		/******************************************************************
		Get Data Date
		*******************************************************************/
		Set @varLogMsg = 'Get Prior Pay Period Dates'

		Set @dtePayrollEndDate = DateAdd(dd,-1,DateAdd(qq, DateDiff(qq,0,@runDate), 0)) + '23:59:59.997'
		Set @dtePayrollBeginDate = '01/01/' + Cast (Year(@dtePayrollEndDate) As VarChar)

		Select @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @dtePayrollBeginDate, 120) + ' - ' + Convert (VarChar, @dtePayrollEndDate, 120)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 

		/*************************************************************************
		Build Amounts Temp Table
		*************************************************************************/
		Set @varLogMsg = 'Build Amounts Temp Table'

		Select
			CP.MemberID,
			DatePart (Quarter,CP.ClaimPaymentRecordCreateTimestamp) As RepQuarter,
			Sum (Case
					When	COMPRef.ComponentCode <> 'Ovpr'
						And (  COMPRef.BasicBenefitIndicatorCode = 'Y'
							Or CPD.ComponentCode In ('Bb','Pbb','Rbb','Rhbbb','Mpbb','Stdsib')
							Or COMPRef.ComponentCategoryCode In ('Off','Red','Add','Ben','Min')) Then CPD.ComponentAmount
					Else 0
				 End * Case When CPS.ClaimPaymentStatusCode In ('Rcom','Radv','Rpnd','Spnd','Scom') Then -1 Else 1 End) As BenefitAmount,
			Sum (Case
					When	COMPRef.ComponentCode = 'Ovpr' Then CPD.ComponentAmount
					Else 0
			End * Case When CPS.ClaimPaymentStatusCode In ('Rcom','Radv','Rpnd','Spnd','Scom') Then -1 Else 1 End) As AdjustmentAmount
		Into #TmpAmount
		From DataIOClaimPayment CP
		Inner Join DataIOClaimPaymentDetail CPD
			On	CPD.mapJobID = CP.mapJobID
			And CPD.ClaimID = CP.ClaimID
			And CPD.ClaimPaymentID = CP.ClaimPaymentId
		Inner Join basComponentRefTable COMPRef
			On	CP.mapJobID = COMPRef .mapJobID
			And CPD.ComponentCode = COMPRef.ComponentCode
		Inner Join DataIOClaimPaymentStatus CPS
		On CPS.mapJobID = CP.mapJobID
			And CPS.ClaimID = CP.ClaimID
			And CPS.ClaimPaymentID = CP.ClaimPaymentID
		Where CP.mapJobID = @intJobID
		Group By
			CP.MemberID, DatePart (Quarter,CP.ClaimPaymentRecordCreateTimestamp)

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

  		/*******************************************************************************************
		Update Amounts
		*******************************************************************************************/
		Set @varLogMsg = 'Update Amounts'

		Update DO
			Set Field4 =  IsNull (TA1.BenefitAmount,0),
				Field5 =  IsNull (TA1.AdjustmentAmount,0),
				Field6 =  IsNull (TA2.BenefitAmount,0),
				Field7 =  IsNull (TA2.AdjustmentAmount,0),
				Field8 =  IsNull (TA3.BenefitAmount,0),
				Field9 =  IsNull (TA3.AdjustmentAmount,0),
				Field10 =  IsNull (TA4.BenefitAmount,0),
				Field11 =  IsNull (TA4.AdjustmentAmount,0),
				Field12 =  IsNull (TA1.BenefitAmount,0) + IsNull (TA2.BenefitAmount,0) + IsNull (TA3.BenefitAmount,0) + IsNull (TA4.BenefitAmount,0),
				Field13 =  IsNull (TA1.AdjustmentAmount,0) + IsNull (TA2.AdjustmentAmount,0) + IsNull (TA3.AdjustmentAmount,0) + IsNull (TA4.AdjustmentAmount,0)
		From DataIOGenericBAS DO
		Left Join #TmpAmount TA1
			On	TA1.MemberID = DO.KeyField1
			And	TA1.RepQuarter = 1
		Left Join #TmpAmount TA2
			On	TA2.MemberID = DO.KeyField1
			And	TA2.RepQuarter = 2
		Left Join #TmpAmount TA3
			On	TA3.MemberID = DO.KeyField1
			And	TA3.RepQuarter = 3
		Left Join #TmpAmount TA4
			On	TA4.MemberID = DO.KeyField1
			And	TA4.RepQuarter = 4
		Where	mapJobID = @intJobID   
			AND mapRecordType = 'D'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

  		/*******************************************************************************************
		Error Out Blank Amount Records
		*******************************************************************************************/
		Set @varLogMsg = 'Error Out Blank Amount Records'

		Update DO
			Set mapErrorCode = '99'
		From DataIOGenericBAS DO
		Where	mapJobID = @intJobID   
			And mapRecordType = 'D'
			And Cast (DO.Field4 As Decimal(15,2)) = 0.00
			And Cast (DO.Field5 As Decimal(15,2)) = 0.00
			And Cast (DO.Field6 As Decimal(15,2)) = 0.00
			And Cast (DO.Field7 As Decimal(15,2)) = 0.00
			And Cast (DO.Field8 As Decimal(15,2)) = 0.00
			And Cast (DO.Field9 As Decimal(15,2)) = 0.00
			And Cast (DO.Field10 As Decimal(15,2)) = 0.00
			And Cast (DO.Field11 As Decimal(15,2)) = 0.00
			And Cast (DO.Field12 As Decimal(15,2)) = 0.00
			And Cast (DO.Field13 As Decimal(15,2)) = 0.00

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

	End Try
	Begin Catch

	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID)

		-- Store the Error Message in the var  
		SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)  

		--This will Raise the Error with the SP Name :: Error Message Set Above  
		Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')  
	 
		/*************************************************************************  
		Log Error and Conclude Job Logging to mapDataProcessorMonitor  
		*************************************************************************/  
		EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0  
	  
	 RAISERROR(@varMessage, 16, 1)  
	  
End Catch
End