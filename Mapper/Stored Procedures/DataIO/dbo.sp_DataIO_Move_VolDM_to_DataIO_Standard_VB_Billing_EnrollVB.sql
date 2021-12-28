Create Procedure stage.sp_DataIO_Move_VolDM_to_DataIO_Standard_VB_Billing_EnrollVB
(
	@intClientID int,
	@intJobID int,
	@intSystemID int,
	@intDirectionFlag int
)

As 
Begin

	/******************************************************************
	Purpose : This Proc will populate the DataIOCaseCustomizationChange
	table using standard logic

	Table(s): DataIOCaseCustomizationChange

	Inputs : mapClientID
	mapJobID
	mapSystemID
	mapDirectionFlag

	Returns : None

	Authors : Sean Macklin 12-Dec-2016 QC#206995

	History:

	Notes:

	Declare @intClientID int
	Declare @intJobID int
	Declare @intSystemID int
	Declare @intDirectionFlag int

	Set @intClientID = 30002
	Set @intJobID = 1614
	Set @intSystemID = 3
	Set @intDirectionFlag = 1

	Exec sp_DataIO_Move_VolDM_to_DataIO_Policy_Change_EnrollVB @intClientID,
	@intJobID,
	@intSystemID,
	@intDirectionFlag

	*******************************************************************/
	Declare @intError int
	Declare @intJobRunLogID int
	Declare @varMessage varchar(2000)
	Declare @varSPName varchar(100)
	Declare @varLogMsg varchar(255)
	Declare @varChangeCodes varchar(255)
	Declare @varChangesOnly varchar(255)
	Declare @varGrouping varchar(255)
	Declare @vcRegValue varchar(255)
	Declare @vcRetainTermPrem varchar(255)
	Declare @vcCustomProduct varchar(255)
	Declare @vcIncludeTerms varchar(255)
	Declare @T Varchar(255)


	Set @varSPName = 'sp_DataIO_Move_VolDM_to_DataIO_Policy_Change_EnrollVB'

	Begin Try
		/******************************************************************
		Get Registry Key Values
		*******************************************************************/
		Set @varLogMsg = 'Get Registry Key Values'

		Exec sp_mapGetDBRegValue @intClientID,
								@intJobID,
								'CurrentJobRunLogID',
								@vcRegValue OUTPUT

		Exec sp_mapGetDBRegValue @intClientID,
								@intJobID,
								'VBChangeCodeNotIn',
								@varChangeCodes OUTPUT

		Exec sp_mapGetDBRegValue @intClientID,
								@intJobID,
								'VBChangesOnly',
								@varChangesOnly OUTPUT

		Exec sp_mapGetDBRegValue @intClientID,
								@intJobID,
								'VBGrouping',
								@varGrouping OUTPUT

		Exec sp_mapGetDBRegValue @intClientID,
								@intJobID,
								'VBRetainTermPremium',
								@vcRetainTermPrem OUTPUT

		Exec sp_mapGetDBRegValue @intClientID,
								@intJobID,
								'VBCustomProductConversion',
								@vcCustomProduct OUTPUT

		Exec sp_mapGetDBRegValue @intClientID,
								@intJobID,
								'VBIncludeTermsOnFullFileFromChangeView',
								@vcIncludeTerms OUTPUT

		Set @intJobRunLogID = @vcRegValue

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Custom Product Conversion
		*******************************************************************/
		If (@vcCustomProduct = '1')
		Begin
			Set @varLogMsg = 'Custom Product Conversion'
			Exec sp_Conversion @intClientID, @intJobID, 'voldmCaseCustomizationChange'
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
		End
		/******************************************************************
		Move Data to DataIOCaseCustomizationChange
		*******************************************************************/
		Set @varLogMsg = 'Move Data to DataIOCaseCustomizationChange'

		Insert Into DataIOCaseCustomizationChange (
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			mapRecordType,
			mapActionCode,
			mapErrorCode,
			SourcePolicyID,
			ChangeTypeCode,
			TaxPayerID,
			EmployerAssignedEmployeeID,
			OwnerName,
			InsuredName,
			BillPremiumAmount,
			MonthlyPremiumAmount,
			AnnualPremiumAmount,
			BillFrequencyCode,
			BusinessLineCode,
			SourceProductID,
			PolicyChangeCode,
			AssigningSourceSystemCode,
			PolicyStatusCode,
			OriginalPolicyIssueDate,
			OriginalPolicyEffectiveDate,
			SourceGroupID,
			SourceDivisionID,
			BillDivisionSectionCode,
			PolicyRelationshipCode,
			PolicyBenefitAmount,
			ChilderTermRiderIndicator,
			ChilderTermBenefitAmount,
			SpouseIndicator,
			SpouseBenefitAmount,
			OwnerFirstLineAddress,
			OwnerSecondLineAddress,
			OwnerThirdLineAddress,
			OwnerCityName,
			OwnerJurisdictionCode,
			OwnerPostalCode,
			PremiumCollectionCode,
			InsuredBirthDate,
			InsuredGenderCode,
			OriginalSourcePolicyID,
			OriginalAssigningSourceSystemCode,
			OriginalSourceGroupID,
			OriginalSourceDivisionID,
			ConversionIndicator)
		Select
			@intJobID, -- [mapJobID]
			@intJobRunLogID, -- [mapJobRunLogID]
			@intDirectionFlag, -- [mapDirectionFlag]
			@intSystemID, -- [mapSystemID]
			@intClientID, -- [mapClientID]
			NULL, -- [mapRecordType]
			NULL, -- [mapActionCode]
			NULL, -- [mapErrorCode]
			SourcePolicyID,
			ChangeTypeCode,
			TaxPayerID,
			EmployerAssignedEmployeeID,
			OwnerName,
			InsuredName,
			BillPremiumAmount,
			MonthlyPremiumAmount,
			AnnualPremiumAmount,
			BillFrequencyCode,
			BusinessLineCode,
			SourceProductID,
			PolicyChangeCode,
			AssigningSourceSystemCode,
			PolicyStatusCode,
			OriginalPolicyIssueDate,
			OriginalPolicyEffectiveDate,
			SourceGroupID,
			SourceDivisionID,
			BillDivisionSectionCode,
			PolicyRelationshipCode,
			PolicyBenefitAmount,
			ChilderTermRiderIndicator,
			ChilderTermBenefitAmount,
			SpouseIndicator,
			SpouseBenefitAmount,
			OwnerFirstLineAddress,
			OwnerSecondLineAddress,
			OwnerThirdLineAddress,
			OwnerCityName,
			OwnerJurisdictionCode,
			OwnerPostalCode,
			PremiumCollectionCode,
			InsuredBirthDate,
			InsuredGenderCode,
			OriginalSourcePolicyID,
			OriginalAssigningSourceSystemCode,
			OriginalSourceGroupID,
			OriginalSourceDivisionID,
			ConversionIndicator
		From voldmCaseCustomizationChange V
		Inner Join mapJobVBGroupProduct P
			On	V.mapJobID = P.mapJobID
			And V.SourceGroupId = P.GroupId
			And V.SourceProductID = P.ProductID
		Where	V.mapJobID = @intJobID
			And P.Active = 1

		Set @varLogMsg = @varLogMsg + ' ' + Cast (@@RowCount As Varchar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Map ProductID
		*******************************************************************/
		Set @varLogMsg = 'Map ProductID'

		Update D
			Set ProductID = P.ProductConversionValue
		From DataIOCaseCustomizationChange D
		Inner Join mapJobVBGroupProduct P
			On	D.mapJobID = P.mapJobID
			And	D.SourceGroupId = P.GroupId
			And	D.SourceProductID = P.ProductID
		Where D.mapJobID = @intJobID

		Set @varLogMsg = @varLogMsg + ' ' + Cast (@@RowCount As Varchar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Break Up Names Into First and Last
		*******************************************************************/

		Set @varLogMsg = 'Break Up Names Into First and Last'

		Update D
			Set OwnerFirstName = Case
									When RTRIM(mx.OwnerName) = '' Then ''
									Else LTRIM(RIGHT(mx.OwnerName, LEN(mx.OwnerName) - CHARINDEX(',',mx.OwnerName)))
								End,
		OwnerLastName = Case
							When RTRIM(mx.OwnerName) = '' Then ''
							Else RTRIM(REPLACE(mx.OwnerName, RTRIM(', ' + LTRIM(RIGHT(mx.OwnerName, LEN(mx.OwnerName) - CHARINDEX(',',mx.OwnerName)))), ''))
						End,
		InsuredFirstName =	Case
								When RTRIM(mx.InsuredName) = '' Then ''
								Else LTRIM(RIGHT(mx.InsuredName, LEN(mx.InsuredName) - CHARINDEX(',',mx.InsuredName)))
							End,
		InsuredLastName =	Case
								When RTRIM(mx.InsuredName) = '' Then ''
								Else RTRIM(REPLACE(mx.InsuredName, RTRIM(', ' + LTRIM(RIGHT(mx.InsuredName, LEN(mx.InsuredName) - CHARINDEX(',',mx.InsuredName)))), ''))
							End
		From DataIOCaseCustomizationChange D
		Inner Join (Select TaxPayerID, MAX(OwnerName) as OwnerName, MAX(InsuredName) as InsuredName
					From DataIOCaseCustomizationChange
					Where mapJobId = @intJobID
					Group By TaxPayerID) mx
			On D.TaxPayerID = mx.TaxPayerID
		Where D.mapJobID = @intJobID

		Set @varLogMsg = @varLogMsg + ' ' + Cast (@@RowCount As Varchar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Map EmployeeID
		If there are multiple EmployerAssignedEmployeeIDs for one person,
		we choose one and map it to the EmployeeID field so that there
		is only one EEID per person.
		*******************************************************************/

		Set @varLogMsg = 'Map EmployeeID'

		Select Distinct TaxPayerID, REPLICATE(' ',20) as EEID Into #tmpEEID
		From DataIOCaseCustomizationChange
		Where mapJobID = @intJobID

		Create Nonclustered Index IDX_t On #tmpEEID (TaxPayerID)

		Update t
			Set EEID = D.EmployerAssignedEmployeeID
		From DataIOCaseCustomizationChange D
		Inner Join #tmpEEID t
			On D.TaxPayerID = t.TaxPayerID
		Where D.mapJobID = @intJobID
			And D.EmployerAssignedEmployeeID = (Select TOP 1 D2.EmployerAssignedEmployeeID
												From DataIOCaseCustomizationChange D2
												Where D2.mapJobID = @intJobID
												And D2.TaxPayerID = D.TaxPayerID
												And LTRIM(D2.EmployerAssignedEmployeeID) <> ''
												ORDER By
												Case When D2.EmployerAssignedEmployeeID = D2.TaxPayerID Then 1 Else 0 End,
												D2.EmployerAssignedEmployeeID DESC)

		Update D
			Set EmployeeID = t.EEID
		From DataIOCaseCustomizationChange D
		Inner Join #tmpEEID t
			On D.TaxPayerID = t.TaxPayerID
		Where D.mapJobID = @intJobID

		Drop Table #tmpEEID

		Set @varLogMsg = @varLogMsg + ' ' + Cast (@@RowCount As Varchar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Mark Change Codes to Exclude
		*******************************************************************/

		Set @varLogMsg = 'Mark Change Codes to Exclude'

		If (@varChangeCodes IS NOT NULL)
		Begin
			Update D
				Set mapErrorCode = 99
			From DataIOCaseCustomizationChange D
			Inner Join (Select RTRIM(LTRIM(items)) as Codes From split(@varChangeCodes,',')) C
			On D.PolicyChangeCode = C.Codes
			And D.mapJobID = @intJobID
		End

		Set @varLogMsg = @varLogMsg + ' ' + Cast (@@RowCount As Varchar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Map ChangeCode_PolicyLevel
		*******************************************************************/

		Set @varLogMsg = 'Map ChangeCode_PolicyLevel'

		Update D
			Set ChangeCode_PolicyLevel =	Case
												When PolicyChangeCode IN ('P','L','I','BI','V','G','PI') Then 'C' -- Change
												When PolicyChangeCode IN ('A','A1','A2') Then 'A' -- Add
												When PolicyChangeCode IN ('T','D','W') Then 'D' -- Term
												When PolicyChangeCode IN ('0') Then '0' -- NoChange
												Else PolicyChangeCode
											End
		From DataIOCaseCustomizationChange D
		Where mapJobID = @intJobID
		And mapErrorCode IS NULL

		Set @varLogMsg = @varLogMsg + ' ' + Cast (@@RowCount As Varchar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Consolidate ChangeCode at SSN Level
		*******************************************************************/

		Set @varLogMsg = 'Consolidate Change Code at SSN Level'

		Select Distinct TaxPayerID, 0 as Change, 0 as [Add], 0 as Term, 0 as NoChange Into #tmpCodeS
		From DataIOCaseCustomizationChange
		Where mapJobID = @intJobID
		And mapErrorCode IS NULL

		Create Nonclustered Index IDX_t On #tmpCodeS (TaxPayerID)

		Update t
			Set Change = 1
		From #tmpCodeS t
		Inner Join (Select Distinct TaxPayerID
					From DataIOCaseCustomizationChange
					Where mapJobID = @intJobID
					And mapErrorCode IS NULL
					And PolicyChangeCode IN ('P','L','I','BI','V','G','PI')) D
			On D.TaxPayerID = t.TaxPayerID

		Update t
			Set [Add] = 1
		From #tmpCodeS t
		Inner Join (Select Distinct TaxPayerID
					From DataIOCaseCustomizationChange
					Where mapJobID = @intJobID
					And mapErrorCode IS NULL
					And PolicyChangeCode IN ('A','A1','A2')) D
			On D.TaxPayerID = t.TaxPayerID

		Update t
			Set Term = 1
		From #tmpCodeS t
		Inner Join (Select Distinct TaxPayerID
					From DataIOCaseCustomizationChange
					Where mapJobID = @intJobID
					And mapErrorCode IS NULL
					And PolicyChangeCode IN ('T','D','W')) D
			On D.TaxPayerID = t.TaxPayerID

		Update t
			Set NoChange = 1
		From #tmpCodeS t
		Inner Join (Select Distinct TaxPayerID
					From DataIOCaseCustomizationChange
					Where mapJobID = @intJobID
					And mapErrorCode IS NULL
					And PolicyChangeCode IN ('0')) D
			On D.TaxPayerID = t.TaxPayerID

		Update D
			Set ChangeCode_SSNLevel =	Case
											When Change = 0 And [Add] = 0 And Term = 0 Then '0'
											When Change = 0 And [Add] = 1 And Term = 0 And NoChange = 0 Then 'A'
											When Change = 0 And [Add] = 0 And Term = 1 And NoChange = 0 Then 'D'
											Else 'C'
										End
		From DataIOCaseCustomizationChange D
		Inner Join #tmpCodeS t
			On D.TaxPayerID = t.TaxPayerID
		Where D.mapJobID = @intJobID
			And mapErrorCode IS NULL

		Set @varLogMsg = @varLogMsg + ' ' + Cast (@@RowCount As Varchar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		DROP Table #tmpCodeS

		/******************************************************************
		Consolidate ChangeCode at SSN-Product Level
		*******************************************************************/

		Set @varLogMsg = 'Consolidate Change Code at SSN-Product Level'

		Select Distinct TaxPayerID, ProductID, 0 as Change, 0 as [Add], 0 as Term, 0 as NoChange Into #tmpCodeP
		From DataIOCaseCustomizationChange
		Where mapJobID = @intJobID
		And mapErrorCode IS NULL

		Create Nonclustered Index IDX_t On #tmpCodeP (TaxPayerID, ProductID)

		Update t
			Set Change = 1
		From #tmpCodeP t
		Inner Join (Select Distinct TaxPayerID, ProductID
					From DataIOCaseCustomizationChange
					Where mapJobID = @intJobID
					And mapErrorCode IS NULL
					And PolicyChangeCode IN ('P','L','I','BI','V','G','PI')) D
			On	D.TaxPayerID = t.TaxPayerID
			And D.ProductID = t.ProductID

		Update t
			Set [Add] = 1
		From #tmpCodeP t
		Inner Join (Select Distinct TaxPayerID, ProductID
					From DataIOCaseCustomizationChange
					Where mapJobID = @intJobID
					And mapErrorCode IS NULL
					And PolicyChangeCode IN ('A','A1','A2')) D
			On	D.TaxPayerID = t.TaxPayerID
			And D.ProductID = t.ProductID

		Update t
			Set Term = 1
		From #tmpCodeP t
		Inner Join (Select Distinct TaxPayerID, ProductID
					From DataIOCaseCustomizationChange
					Where mapJobID = @intJobID
					And mapErrorCode IS NULL
					And PolicyChangeCode IN ('T','D','W')) D
			On	D.TaxPayerID = t.TaxPayerID
			And D.ProductID = t.ProductID

		Update t
			Set NoChange = 1
		From #tmpCodeP t
		Inner Join (Select Distinct TaxPayerID, ProductID
					From DataIOCaseCustomizationChange
					Where mapJobID = @intJobID
					And mapErrorCode IS NULL
					And PolicyChangeCode IN ('0')) D
			On	D.TaxPayerID = t.TaxPayerID
			And D.ProductID = t.ProductID

		Update D
			Set ChangeCode_SSNProductLevel =	Case
													When Change = 0 And [Add] = 0 And Term = 0 Then '0'
													When Change = 0 And [Add] = 1 And Term = 0 And NoChange = 0 Then 'A'
													When Change = 0 And [Add] = 0 And Term = 1 And NoChange = 0 Then 'D'
													Else 'C'
												End
		From DataIOCaseCustomizationChange D
		Inner Join #tmpCodeP t
			On	D.TaxPayerID = t.TaxPayerID
			And D.ProductID = t.ProductID
		Where	D.mapJobID = @intJobID
			And mapErrorCode IS NULL

		Set @varLogMsg = @varLogMsg + ' ' + Cast (@@RowCount As Varchar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		Drop Table #tmpCodeP

		If (@vcRetainTermPrem IS NULL OR @vcRetainTermPrem = '0')
		Begin
			/******************************************************************
			Conslidate Premium at SSN Level
			*******************************************************************/

			Set @varLogMsg = 'Conslidate Premium at SSN Level'

			Update D
			Set BillPremiumAmount_SSNLevel = PREM.BillPremiumAmount,
				MonthlyPremiumAmount_SSNLevel = PREM.MonthlyPremiumAmount,
				AnnualPremiumAmount_SSNLevel = PREM.AnnualPremiumAmount,
				PolicyBenefitAmount_SSNLevel = PREM.PolicyBenefitAmount
			From DataIOCaseCustomizationChange D
			Inner Join
			(Select TaxPayerID,
					ISNULL(SUM(Convert(Decimal(12,2), BillPremiumAmount)), 0.00) as BillPremiumAmount,
					ISNULL(SUM(Convert(Decimal(12,2), MonthlyPremiumAmount)), 0.00) as MonthlyPremiumAmount,
					ISNULL(SUM(Convert(Decimal(12,2), AnnualPremiumAmount)), 0.00) as AnnualPremiumAmount,
					ISNULL(SUM(Convert(Decimal(12,2), PolicyBenefitAmount)), 0.00) as PolicyBenefitAmount
					From DataIOCaseCustomizationChange DW
					Where mapJobID = @intJobID
					And mapErrorCode IS NULL
					And PolicyChangeCode NOT IN ('D','W','T')
					Group By TaxPayerID) PREM
			On D.TaxPayerID = PREM.TaxPayerID
			Where	D.mapJobID = @intJobID
				And D.mapErrorCode IS NULL

			Set @varLogMsg = @varLogMsg + ' ' + Cast (@@RowCount As Varchar(10))
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

			/******************************************************************
			Conslidate Premium at SSN-Product Level
			*******************************************************************/

			Set @varLogMsg = 'Conslidate Premium at SSN-Product Level'

			Update D
			Set BillPremiumAmount_SSNProductLevel = PREM.BillPremiumAmount,
				MonthlyPremiumAmount_SSNProductLevel = PREM.MonthlyPremiumAmount,
				AnnualPremiumAmount_SSNProductLevel = PREM.AnnualPremiumAmount,
				PolicyBenefitAmount_SSNProductLevel = PREM.PolicyBenefitAmount
			From DataIOCaseCustomizationChange D
			Inner Join
			( Select TaxPayerID,
					ProductID,
					ISNULL(SUM(Convert(Decimal(12,2), BillPremiumAmount)), 0.00) as BillPremiumAmount,
					ISNULL(SUM(Convert(Decimal(12,2), MonthlyPremiumAmount)), 0.00) as MonthlyPremiumAmount,
					ISNULL(SUM(Convert(Decimal(12,2), AnnualPremiumAmount)), 0.00) as AnnualPremiumAmount,
					ISNULL(SUM(Convert(Decimal(12,2), PolicyBenefitAmount)), 0.00) as PolicyBenefitAmount
					From DataIOCaseCustomizationChange DW
					Where mapJobID = @intJobID
					And mapErrorCode IS NULL
					And PolicyChangeCode NOT IN ('D','W','T')
					Group By TaxPayerID, ProductID) PREM
			On	D.TaxPayerID = PREM.TaxPayerID
			And D.ProductID = PREM.ProductID
			Where	D.mapJobID = @intJobID
				And D.mapErrorCode IS NULL

			Set @varLogMsg = @varLogMsg + ' ' + Cast (@@RowCount As Varchar(10))
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

			/******************************************************************
			Update Premium For Terms
			*******************************************************************/

			Set @varLogMsg = 'Update Premium For Terms'

			Update D
			Set BillPremiumAmount_SSNProductLevel = 0.00,
				MonthlyPremiumAmount_SSNProductLevel = 0.00,
				AnnualPremiumAmount_SSNProductLevel = 0.00
			From DataIOCaseCustomizationChange D
			Where	mapJobID = @intJobID
				And mapErrorCode IS NULL
				And ChangeCode_SSNProductLevel = 'D'

			Update D
			Set BillPremiumAmount_SSNLevel = 0.00,
				MonthlyPremiumAmount_SSNLevel = 0.00,
				AnnualPremiumAmount_SSNLevel = 0.00
			From DataIOCaseCustomizationChange D
			Where	mapJobID = @intJobID
				And mapErrorCode IS NULL
				And ChangeCode_SSNLevel = 'D'

			Set @varLogMsg = @varLogMsg + ' ' + Cast (@@RowCount As Varchar(10))
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		End
		Else
		Begin
			/******************************************************************
			Conslidate Premium at SSN Level (include Term Prem)
			*******************************************************************/

			Set @varLogMsg = 'Conslidate Premium at SSN Level (include Term Prem)'

			Update D
			Set BillPremiumAmount_SSNLevel = PREM.BillPremiumAmount,
				MonthlyPremiumAmount_SSNLevel = PREM.MonthlyPremiumAmount,
				AnnualPremiumAmount_SSNLevel = PREM.AnnualPremiumAmount,
				PolicyBenefitAmount_SSNLevel = PREM.PolicyBenefitAmount
			From DataIOCaseCustomizationChange D
			Inner Join (Select TaxPayerID,
						ISNULL(SUM(Convert(Decimal(12,2), BillPremiumAmount)), 0.00) as BillPremiumAmount,
						ISNULL(SUM(Convert(Decimal(12,2), MonthlyPremiumAmount)), 0.00) as MonthlyPremiumAmount,
						ISNULL(SUM(Convert(Decimal(12,2), AnnualPremiumAmount)), 0.00) as AnnualPremiumAmount,
						ISNULL(SUM(Convert(Decimal(12,2), PolicyBenefitAmount)), 0.00) as PolicyBenefitAmount
						From DataIOCaseCustomizationChange DW
						Where mapJobID = @intJobID
						And mapErrorCode IS NULL
						Group By TaxPayerID) PREM
			On D.TaxPayerID = PREM.TaxPayerID
			Where	D.mapJobID = @intJobID
				And D.mapErrorCode IS NULL

			Set @varLogMsg = @varLogMsg + ' ' + Cast (@@RowCount As Varchar(10))
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

			/******************************************************************
			Conslidate Premium at SSN-Product Level (include Term Prem)
			*******************************************************************/

			Set @varLogMsg = 'Conslidate Premium at SSN-Product Level (include Term Prem)'

			Update D
			Set BillPremiumAmount_SSNProductLevel = PREM.BillPremiumAmount,
				MonthlyPremiumAmount_SSNProductLevel = PREM.MonthlyPremiumAmount,
				AnnualPremiumAmount_SSNProductLevel = PREM.AnnualPremiumAmount,
				PolicyBenefitAmount_SSNProductLevel = PREM.PolicyBenefitAmount
			From DataIOCaseCustomizationChange D
			Inner Join (Select TaxPayerID,
						ProductID,
						ISNULL(SUM(Convert(Decimal(12,2), BillPremiumAmount)), 0.00) as BillPremiumAmount,
						ISNULL(SUM(Convert(Decimal(12,2), MonthlyPremiumAmount)), 0.00) as MonthlyPremiumAmount,
						ISNULL(SUM(Convert(Decimal(12,2), AnnualPremiumAmount)), 0.00) as AnnualPremiumAmount,
						ISNULL(SUM(Convert(Decimal(12,2), PolicyBenefitAmount)), 0.00) as PolicyBenefitAmount
						From DataIOCaseCustomizationChange DW
						Where mapJobID = @intJobID
						And mapErrorCode IS NULL
						Group By TaxPayerID, ProductID) PREM
			On	D.TaxPayerID = PREM.TaxPayerID
			And D.ProductID = PREM.ProductID
			Where	D.mapJobID = @intJobID
				And D.mapErrorCode IS NULL

			Set @varLogMsg = @varLogMsg + ' ' + Cast (@@RowCount As Varchar(10))
			Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		End

		/******************************************************************
		Map GroupIdentifier and DivisionSectionNumber at SSN Level
		*******************************************************************/

		Set @varLogMsg = 'Map GroupIdentifier and DivisionSectionNumber at SSN Level'

		Update D
			Set GroupIdentifier_SSNLevel = GroupIdentifier,
				DivisionSectionNumber_SSNLevel = DivisionSectionNumber
		From DataIOCaseCustomizationChange D
		Inner Join (Select TaxPayerID,
					Case
					When AssigningSourceSystemCode = 'CLONE' Then MAX(SourceDivisionID)
					Else MAX(SourceGroupID)
					End as GroupIdentifier,
					Case
					When AssigningSourceSystemCode = 'CLONE' Then MAX(BillDivisionSectionCode)
					Else MAX(SourceDivisionID)
					End as DivisionSectionNumber,
					R
					From
					(Select TaxPayerID, AssigningSourceSystemCode, SourceDivisionID, SourceGroupID, BillDivisionSectionCode,
							RANK() OVER (PARTITION By TaxPayerID ORDER By Case
																			When AssigningSourceSystemCode = 'CLONE' Then 0
																			When AssigningSourceSystemCode = 'LF70' Then 1
																			When AssigningSourceSystemCode = 'CIA' Then 2 Else 1
																		End) as R
					From DataIOCaseCustomizationChange
					Where mapJobID = @intJobID
					And mapErrorCode IS NULL) M
					Group By TaxPayerID, AssigningSourceSystemCode, R) T
		On D.TaxPayerID = T.TaxPayerID
		Where D.mapJobID = @intJobID
		And T.R = 1

		Set @varLogMsg = @varLogMsg + ' ' + Cast (@@RowCount As Varchar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Map GroupIdentifier and DivisionSectionNumber at SSNProduct Level
		*******************************************************************/

		Set @varLogMsg = 'Map GroupIdentifier and DivisionSectionNumber at SSNProduct Level'

		Update D
			Set GroupIdentifier_SSNProductLevel = GroupIdentifier,
				DivisionSectionNumber_SSNProductLevel = DivisionSectionNumber
		From DataIOCaseCustomizationChange D
		Inner Join (Select TaxPayerID,
					ProductID,
					Case
					When AssigningSourceSystemCode = 'CLONE' Then MAX(SourceDivisionID)
					Else MAX(SourceGroupID)
					End as GroupIdentifier,
					Case
					When AssigningSourceSystemCode = 'CLONE' Then MAX(BillDivisionSectionCode)
					Else MAX(SourceDivisionID)
					End as DivisionSectionNumber,
					R
					From
					(Select TaxPayerID, ProductID, AssigningSourceSystemCode, SourceDivisionID, SourceGroupID, BillDivisionSectionCode,
					RANK() OVER (PARTITION By TaxPayerID,
					ProductID
					ORDER By Case When AssigningSourceSystemCode = 'CLONE' Then 0
					When AssigningSourceSystemCode = 'LF70' Then 1
					When AssigningSourceSystemCode = 'CIA' Then 2 Else 1 End) as R
					From DataIOCaseCustomizationChange
					Where mapJobID = @intJobID
					And mapErrorCode IS NULL) M
					Group By TaxPayerID, ProductID, AssigningSourceSystemCode, R
					) T
		On D.TaxPayerID = T.TaxPayerID
		And D.ProductID = T.ProductID
		Where D.mapJobID = @intJobID
		And T.R = 1

		Set @varLogMsg = @varLogMsg + ' ' + Cast (@@RowCount As Varchar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Mark Records to Exclude for Full File

		For full files, we exclude terms. For change files, we exclude
		records that have not changed.
		*******************************************************************/
		Set @varLogMsg = 'Mark Records to Exclude for Full File'

		Set @vcIncludeTerms = ISNULL(@vcIncludeTerms, '0')

			If (@varGrouping = 'Policy' OR @varGrouping IS NULL)
			Begin
				Update D
				Set mapErrorCode = 98
				From DataIOCaseCustomizationChange D
				Inner Join mapJobVBGroupProduct GP
					On	GP.mapJobID = D.mapJobID
					And	GP.GroupID = D.SourceGroupID
					And GP.ProductID = D.ProductID
					And isnull (GP.ChangesOnly,0) = 0
				Where D.mapJobID = @intJobID
				And D.mapErrorCode IS NULL
				And D.ChangeCode_PolicyLevel = 'D'
				And @vcIncludeTerms = '0'
				Set @t = ' ' + Cast (@@RowCount As Varchar(10))
			End
			Else If (@varGrouping = 'SSN')
			Begin
				Update D
				Set mapErrorCode = 98
				From DataIOCaseCustomizationChange D
				Inner Join mapJobVBGroupProduct GP
					On	GP.mapJobID = D.mapJobID
					And	GP.GroupID = D.SourceGroupID
					And GP.ProductID = D.ProductID
					And isnull (GP.ChangesOnly,0) = 0
				Where D.mapJobID = @intJobID
				And D.mapErrorCode IS NULL
				And D.ChangeCode_SSNLevel = 'D'
				And @vcIncludeTerms = '0'
				Set @t = ' ' + Cast (@@RowCount As Varchar(10))
			End
			Else If (@varGrouping = 'SSNProduct')
			Begin
				Update D
				Set mapErrorCode = 98
				From DataIOCaseCustomizationChange D
				Inner Join mapJobVBGroupProduct GP
					On	GP.mapJobID = D.mapJobID
					And	GP.GroupID = D.SourceGroupID
					And GP.ProductID = D.ProductID
					And isnull (GP.ChangesOnly,0) = 0
				Where D.mapJobID = @intJobID
				And D.mapErrorCode IS NULL
				And D.ChangeCode_SSNProductLevel = 'D'
				And @vcIncludeTerms = '0'
				Set @t = ' ' + Cast (@@RowCount As Varchar(10))
			End
			Else
			Begin
				Set @varMessage = @varSPName + ' :: ' + 'VBGrouping Registry Key has an invalid value. Valid values are SSN, SSNProduct, or Policy. A NULL value defaults to Policy.'
				RAISERROR(@varMessage, 16, 1)
			End

		Set @varLogMsg = @varLogMsg + @t
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Mark Records to Exclude for Change File

		For full files, we exclude terms. For change files, we exclude
		records that have not changed.
		*******************************************************************/
		Set @varLogMsg = 'Mark Records to Exclude for Change File'

		Set @vcIncludeTerms = ISNULL(@vcIncludeTerms, '0')

			If (@varGrouping = 'Policy' OR @varGrouping IS NULL)
			Begin
				Update D
				Set mapErrorCode = 98
				From DataIOCaseCustomizationChange D
				Inner Join mapJobVBGroupProduct GP
					On	GP.mapJobID = D.mapJobID
					And	GP.GroupID = D.SourceGroupID
					And GP.ProductID = D.ProductID
					And isnull (GP.ChangesOnly,0) = 1
				Where D.mapJobID = @intJobID
				And D.mapErrorCode IS NULL
				And D.ChangeCode_PolicyLevel = '0'
				Set @t = ' ' + Cast (@@RowCount As Varchar(10))
			End
			Else If (@varGrouping = 'SSN')
			Begin
				Update D
				Set mapErrorCode = 98
				From DataIOCaseCustomizationChange D
				Inner Join mapJobVBGroupProduct GP
					On	GP.mapJobID = D.mapJobID
					And	GP.GroupID = D.SourceGroupID
					And GP.ProductID = D.ProductID
					And isnull (GP.ChangesOnly,0) = 1
				Where D.mapJobID = @intJobID
				And D.mapErrorCode IS NULL
				And D.ChangeCode_SSNLevel = '0'
				Set @t = ' ' + Cast (@@RowCount As Varchar(10))
			End
			Else If (@varGrouping = 'SSNProduct')
			Begin
				Update D
					Set mapErrorCode = 98
				From DataIOCaseCustomizationChange D
				Inner Join mapJobVBGroupProduct GP
					On	GP.mapJobID = D.mapJobID
					And	GP.GroupID = D.SourceGroupID
					And GP.ProductID = D.ProductID
					And isnull (GP.ChangesOnly,0) = 1
				Where	D.mapJobID = @intJobID
					And D.mapErrorCode IS NULL
					And D.ChangeCode_SSNProductLevel = '0'
				Set @t = ' ' + Cast (@@RowCount As Varchar(10))
			End
			Else
			Begin
				Set @varMessage = @varSPName + ' :: ' + 'VBGrouping Registry Key has an invalid value. Valid values are SSN, SSNProduct, or Policy. A NULL value defaults to Policy.'
				RAISERROR(@varMessage, 16, 1)
			End

		Set @varLogMsg = @varLogMsg + @t
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Move Dependent Data
		*******************************************************************/
		Set @varLogMsg = 'Move Dependent Data'

		Exec sp_DataIO_Move_Vol_Policy_Curr_Dependents_to_DataIO_Standard_VB @intClientID, @intJobID, @intSystemID, @intDirectionFlag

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
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0,0 

		RaisError(@varMessage, 16, 1) 
	 
	End Catch

End

go
dba.stagetodbo
go
