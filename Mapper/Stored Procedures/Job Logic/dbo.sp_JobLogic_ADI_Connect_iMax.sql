Create Procedure stage.sp_JobLogic_ADI_Connect_iMax (
	@intClientID as int,
	@intJobID as int,
	@intJobRunLogID as int,
	@intSystemID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : Performs custom logic for the ADI Connect iMax outbound feed
	Returns :

	Authors : Sean Macklin 9-Mar-2015 QC#201185 

	History:

	Notes:

	*******************************************************************/

	Declare @varLogMsg varchar(500)
	Declare @vcRegValue varchar(255)
	Declare @varSPName varchar(200)
	Declare @varMessage varchar(200)


	/*
	Declare @intClientID int
	Declare @intJobID int
	Declare @intJobRunLogID int
	Declare @intSystemID int
	Declare @intTestMode int
	Declare @intAuditMode int
	Declare @intTrackChanges int

	SET @intClientID = 30012
	SET @intJobID = 3856
	SET @intJobRunLogID = -1
	SET @intSystemID = 0
	SET @intTestMode = 0
	SET @intAuditMode = 0
	SET @intTrackChanges = 1
	*/

	Begin Try
		Set @varSPName = 'sp_JobLogic_ADI_Connect_iMax'

		/******************************************************************
		Update Spouse Details
		*******************************************************************/
		Set @varLogMsg = 'Update Spouse Details'

		Update D
			Set	D.Field35 = Me.FirstName,
				D.Field36 = Me.LastName,
				D.Field37 = Convert (VarChar,Cast (ME.BirthDate As Date)),
				D.Field38 = Me.Gender,
				D.Field39 = Case
								When ME.TobaccoUsage = 1 Then 'Y'
								Else 'N'
							End
		From DataIOGenericBenefitFocus D
		Inner Join DataIOiMaxMember Me
			On	Me.mapJobId = D.mapJobId
			And Me.ContractId = D.Field60
			And Me.Relationship In ('SPOUSE','DOMESTIC PARTNER')
		Where D.mapJobId = @intJobID
			And D.Field28 = 'Y'

		Set @varLogMsg= @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Update Beneficiary Details
		*******************************************************************/
		Set @varLogMsg = 'Update Beneficiary Details'

		Select Distinct
			Me.SSN,
			Case CI.PlanId
				When 'GACC' Then '815'
				When 'EGHCI'Then '796' 
				When 'GHI' Then '818'
				Else CI.PlanId
			End As PlanId,
			Ben.Name,
			Ben.Relationship,
			Ben.AllocationPercentage,
			Row_Number() Over ( Partition By Me.SSN,Case CI.PlanId
												When 'GACC' Then '815'
												When 'EGHCI'Then '796' 
												When 'GHI' Then '818'
												Else CI.PlanId
											 End Order By Ben.AllocationPercentage Desc) As Dependent
		Into #TmpBen
		From  DataIOiMaxBenefit Bft
		Inner Join DataIOiMaxMember ME
			On Me.mapJobID = Bft.mapJobID
			And Me.MemberId = BFt.MemberId
		Inner Join DataIOiMaxBeneficiary Ben
			On Ben.mapJobID = Ben.mapJobID
			And Ben.BenefitId = BFt.BenefitId
		Inner Join DataIOiMaxCarrierIdentifier CI
			On CI.mapJobId = Ben.mapJobID
			And CI.BenefitId = Ben.BenefitId
		Where Ben.mapjobid = @intJobID
			And Ben.PrimaryIndicator = 1

		Update D
			Set	D.Field41 = Ben1.Name,
				D.Field43 = Ben1.Relationship,
				D.Field44 = Ben1.AllocationPercentage,
				D.Field45 = Ben2.Name,
				D.Field47 = Ben2.Relationship,
				D.Field48 = Ben2.AllocationPercentage,
				D.Field49 = Ben3.Name,
				D.Field51 = Ben3.Relationship,
				D.Field52 = Ben3.AllocationPercentage,
				D.Field53 = Ben4.Name,
				D.Field55 = Ben4.Relationship,
				D.Field56 = Ben4.AllocationPercentage
		From DataIOGenericBenefitFocus D
		Left Join #TmpBen Ben1
			On  Ben1.SSN =  D.KeyField2
			And Ben1.PlanId = D.KeyField3
			And Ben1.Dependent = 1
		Left Join #TmpBen Ben2
			On  Ben2.SSN =  D.KeyField2
			And Ben2.PlanId = D.KeyField3
			And Ben2.Dependent = 2
		Left Join #TmpBen Ben3
			On  Ben3.SSN =  D.KeyField2
			And Ben3.PlanId = D.KeyField3
			And Ben3.Dependent = 3
		Left Join #TmpBen Ben4
			On  Ben4.SSN =  D.KeyField2
			And Ben4.PlanId = D.KeyField3
			And Ben4.Dependent = 4
		Where D.mapJobId = @intJobID

		Set @varLogMsg= @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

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
