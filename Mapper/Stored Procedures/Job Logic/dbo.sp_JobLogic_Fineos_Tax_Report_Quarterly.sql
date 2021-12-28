Create Procedure stage.sp_JobLogic_Fineos_Tax_Report_Quarterly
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
	Purpose	:	This Proc will run job-specific logic for Fineos Tax Report

	Inputs	:	ClientID
				JobID
				TestMode
				AuditMode
				TrackChanges
			
	Returns	:	None

	Authors	:	Sean Macklin	08-Dec-2021

	History	:	

	Notes	:		

	*******************************************************************/

	Declare	@intError				int
	Declare	@varSPName				varchar(50)
	Declare @varLogMsg				varchar(500)

	Declare @vcRegValue				varchar(255)  
	
	Declare @dRunDate Date
	Declare @QuarterBeginDate Date
	Declare @QuarterEndnDate Date


	/*
		Declare	@intClientID		int
		Declare	@intJobID			int
		Declare	@intJobRunLogID		int
		Declare	@intTestMode		int
		Declare	@intAuditMode		int
		Declare	@intTrackChanges	int

		Set 	@intClientID		= 22043
		Set		@intJobID 			= 2678
		Set		@intJobRunLogID		= -1
		Set		@intTestMode 		= 1
		Set		@intAuditMode		= 0
		Set		@intTrackChanges	= 0
	*/

	Begin Try

		Set @varSPName	= OBJECT_NAME(@@PROCID)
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
			Set @dRunDate = GetDate()
		End
		Else
		Begin
			Set @dRunDate = Convert (Date, @vcRegValue)
		End

		Set @QuarterBeginDate = DateAdd(Quarter, DateDiff(Quarter, 0, @drunDate) - 1,0)              
		Set @QuarterEndnDate = DateAdd (dd,-1,DateAdd(Quarter, DateDiff(Quarter, 0, @drunDate),0)              )

		Set @vcRegValue = NULL

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar(8),@dRunDate,112) 
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Write Detail
		*******************************************************************/
		Set @varLogMsg = 'Write Detail'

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
			Field14,
			Field15,
			Field16,
			Field17,
			Field18,
			Field19,
			Field20,
			Field21,
			Field22,
			Field23,
			Field24,
			Field25,
			Field26,
			Field30,
			Field31,
			Field32)
		Select Distinct
			@intJobID,																												-- mapJobID
			@intJobRunLogID,																										-- mapJobRunLogID
			0,																														-- mapDirectionFlag
			@intSystemID,																											-- mapSystemID
			@intClientID,																											-- mapClientID
			'DT',																													-- mapRecordType
			NULL,																													-- mapActionCode
			NULL,																													-- mapErrorCode
			Rep.FineosTaxReportId,																									-- KeyField1
			Rep.PayeeTaxIdentifier,																									-- KeyField2
			Case
				When Rep.TransactionType = 'Original' And Rep.W2Election = 0 Then '4'
				When Rep.TransactionType = 'Original' And Rep.W2Election = 1 Then '5'
				When Rep.TransactionType = 'Adjustment' Then '6'
			End,																													-- KeyField3
			Rep.PolicyNumber,
			Rep.DivisionID,
			DN.PolicyDivisionName,
			TaxYear,
			TransactionType,
			AdjustmentReason,
			Convert (Varchar,TransactionDate,106),
			ClaimNumber,
			TaxabilityPercentage,
			Convert (Varchar,OriginalTransactionDate,106),
			PayeeTaxIdentifier,
			PayeeFirstName,
			PayeeLastName,
			GrossSickPayAmount,
			FederalWage,
			FederalTaxWithholding,
			StateWage,
			StateTaxWithholding,
			TaxState,
			FutaSutaWage,
			SocialSecurityWage,
			EmployeeSocialSecurityTax,
			MedicareWage,
			EmployeeMedicareTax,
			W2Election,
			FICAMatch,
			Case 
				When dbo.mapValidEmail (Rep.EmailAddress) <> 1 Then JR.Value
				Else Rep.EmailAddress
			End,																													-- Email To
			Case 
				When dbo.mapValidEmail (Rep.EmailAddress) <> 1 Then Rep.PolicyDiv + 'Email Address Not Found'
				Else Rep.PolicyDiv
			End
			+	Case
					When Rep.TransactionType = 'Original' And Rep.W2Election = 0 Then '4'
					When Rep.TransactionType = 'Original' And Rep.W2Election = 1 Then '5'
					When Rep.TransactionType = 'Adjustment' Then '6'
				End,																													-- FileName
		Convert (VarChar,@QuarterBeginDate,101) + ' - ' + Convert (VarChar,@QuarterEndnDate,101)
		From FineosTaxReport Rep
		Left Join FutaSutaReportDivisionName dn
			On Dn.PolicyDiv = Rep.PolicyDiv
		Inner Join mapJobsRegistry JR
			On	JR.mapJobsId = Rep.mapJobId
			And	JR.KeyValue = 'varEmail_Burst_SendTo_NoContact'
		Where	Rep.mapJobId = @intJobID
			And Rep.FicaMatch = 0
			And Cast (Rep.TransactionDate As Date ) >= @QuarterBeginDate
			And Cast (Rep.TransactionDate As Date ) <= @QuarterEndnDate

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg	

	End Try

	Begin Catch
		 Select @varSPName = OBJECT_NAME(@@PROCID)
		 
		 -- Store the Error Message in the var 
		 Select @varLogMsg = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar) 
		 
		 --This will Raise the Error with the SP Name :: Error Message Set Above 
		 Set @varLogMsg = @varSPName + ' :: ' + ISNULL(@varLogMsg,'') 
		 
		 /************************************************************************* 
		 Log Error and Conclude Job Logging to mapDataProcessorMonitor 
		 *************************************************************************/ 
		 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varLogMsg, 0,0 
		 
		 RaisError(@varLogMsg, 16, 1) 
	End Catch

End
Go

Exec dba.StageTodbo
Go
