Create Procedure stage.sp_DataIO_Move_Vol_Policy_Curr_Dependents_to_DataIO_Standard_VB (
	@intClientID int,
	@intJobID int,
	@intSystemID int,
	@intDirectionFlag int)

As
Begin
/******************************************************************
Purpose : This Proc will call the appropriate procedures to move
data from the voldmPolicyCurrentDependents tables to
the DataIO tables for VB Billing jobs
Table(s):

Inputs :	mapClientID
			mapJobID
			mapSystemID
			mapDirectionFlag

Returns :	None

Authors :	Richard W Collins 08/10/2015 QC#203589

History:	Sean Mackin 01-Oct-2015 QC#20488
			- Added logic to split Dependent Full Name		

Notes:
Declare @intClientID int
Declare @intJobID int
Declare @intSystemID int
Declare @intDirectionFlag int

Set @intClientID = 30002
Set @intJobID = 3975
Set @intSystemID = 3
Set @intDirectionFlag = 1

Exec sp_DataIO_Move_Vol_Policy_Curr_Dependents_to_DataIO_Standard_VB	@intClientID,
																		@intJobID,
																		@intSystemID,
																		@intDirectionFlag

*******************************************************************/
	Declare @intError int
	Declare @varSPName varchar(100)
	Declare @varLogMsg varchar(255)
	Declare @varChangeCodes varchar(255)
	Declare @intJobRunLogID int
	Declare @vcRegValue varchar(255)

	Set @varSPName = 'sp_DataIO_Move_Vol_Policy_Curr_Dependents_to_DataIO_Standard_VB'
	Begin Try

		/******************************************************************
		Get JobRunLogID
		*******************************************************************/
		Set @varLogMsg = 'Get JobRunLogID'

		Exec sp_mapGetDBRegValue @intClientID,
								@intJobID,
								'CurrentJobRunLogID',
								@vcRegValue OUTPUT

		Set @intJobRunLogID = @vcRegValue
		Set @vcRegValue = NULL

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Move Data to DataIOPolicyCurrentDependents
		*******************************************************************/
		Set @varLogMsg = 'Move Data to DataIOPolicyCurrentDependents'

		Insert Into DataIOPolicyCurrentDependents (
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			mapRecordType,
			mapActionCode,
			mapErrorCode,
			SourcePolicyID,
			SourceGroupID,
			TaxPayerID,
			SourceProductID,
			SourceDivisionID,
			DependentPolicyID,
			DependentTypeCode,
			DependentFullName,
			DependentFirstName,
			DependentLastName,
			DependentMiddleName,
			DependentGenderCode,
			DependentBirthDate,
			DependentFirstLineAddress,
			DependentSecondLineAddress,
			DependentThirdLineAddress,
			DependentCityName,
			DependentJurisdictionCode,
			DependentPostalCode,
			OriginalPolicyIssueDate,
			OriginalPolicyEffectiveDate,
			PolicyStatusEffectiveDate,
			DependentBillPremiumAmountPolicy,
			BillPremiumAmount,
			BillFrequencyCode,
			CoverageAmount,
			PremiumModeCode,
			RiderIndicator,
			ReinsuranceIndicator,
			ReplacementPolicyIndicator,
			PolicyTypeCode,
			PortabilityIndicator,
			EmployerPaidIndicator,
			CoverageTerminationDate,
			MonthlyPremiumAmount)
		Select Distinct
			@intJobID,					-- [mapJobID]
			@intJobRunLogID,			-- [mapJobRunLogID]
			@intDirectionFlag,			-- [mapDirectionFlag]
			@intSystemID,				-- [mapSystemID]
			@intClientID,				-- [mapClientID]
			NULL,						-- [mapRecordType]
			NULL,						-- [mapActionCode]
			NULL,						-- [mapErrorCode]
			PCD.SourcePolicyID,
			PCD.SourceGroupID,
			PCD.TaxPayerID,
			PCD.SourceProductID,
			PCD.SourceDivisionID,
			PCD.DependentPolicyID,
			Case PCD.DependentTypeCode When 'D' Then 'C' Else PCD.DependentTypeCode End,
			PCD.DependentFullName,
			PCD.DependentFirstName,
			PCD.DependentLastName,
			PCD.DependentMiddleName,
			PCD.DependentGenderCode,
			PCD.DependentBirthDate,
			PCD.DependentFirstLineAddress,
			PCD.DependentSecondLineAddress,
			PCD.DependentThirdLineAddress,
			PCD.DependentCityName,
			PCD.DependentJurisdictionCode,
			PCD.DependentPostalCode,
			PCD.OriginalPolicyIssueDate,
			PCD.OriginalPolicyEffectiveDate,
			PCD.PolicyStatusEffectiveDate,
			PCD.DependentBillPremiumAmountPolicy,
			Cast (Round (Case PCD.BillFrequencyCode 
							When 1 Then Case IsNull (PC.BillFrequencyCode,PCC.BillFrequencyCode)
											When 'WEEK' Then PCD.BillPremiumAmount * 12 / 52
											When 'BIWKY' Then PCD.BillPremiumAmount * 12 / 26
											When 'SEMIMONTH' Then PCD.BillPremiumAmount * 12 / 24
											When 'MONTH' Then PCD.BillPremiumAmount * 12 / 12
											When 'QTR' Then PCD.BillPremiumAmount * 12 / 4
											When 'ANUAL' Then PCD.BillPremiumAmount * 12 
										End
							Else PCD.BillPremiumAmount
						End,2) As Money),
			PCD.BillFrequencyCode,
			CoverageAmount,
			PCD.PremiumModeCode,
			PCD.RiderIndicator,
			PCD.ReinsuranceIndicator,
			PCD.ReplacementPolicyIndicator,
			PCD.PolicyTypeCode,
			PCD.PortabilityIndicator,
			PCD.EmployerPaidIndicator,
			CoverageTerminationDate,
			PCD.BillPremiumAmount
		From voldmPolicyCurrentDependents PCD
		Left Join voldmPolicyCurrent PC
			On PC.mapJobID = PCD.mapJobID
			And PC.SourcePolicyID = PCD.SourcePolicyID
		Left Join voldmCaseCustomizationChange PCC
			On PCC.mapJobID = PCD.mapJobID
			And PCC.SourcePolicyID = PCD.SourcePolicyID
		Left Join mapJobVBGroup G
			On	PCD.mapJobID = G.mapJobID
			And	PCD.SourceGroupID = G.GroupID
		Left Join mapJobVBGroupProduct GP
			On	PCD.mapJobID = GP.mapJobID
			And	PCD.SourceGroupID = GP.GroupID
		Where	PCD.mapJobID = @intJobID
			And	(G.Active = 1 or GP.Active = 1)
			And (   PCD.CoverageTerminationDate Is Null
				 or (    PCD.CoverageTerminationDate = (Select Max (PCD2.CoverageTerminationDate) From voldmPolicyCurrentDependents PCD2
												   Where	PCD2.mapJobId = PCD.mapJobId
														And	PCD2.SourcePolicyID = PCD.SourcePolicyID
														And	PCD2.SourceProductID = PCD.SourceProductID
														And	PCD2.DependentFullName = PCD.DependentFullName)
					 and Not Exists (Select *
									From voldmPolicyCurrentDependents PCD2
									Where	PCD2.mapJobId = PCD.mapJobId
										And	PCD2.SourcePolicyID = PCD.SourcePolicyID
										And	PCD2.SourceProductID = PCD.SourceProductID
										And	PCD2.DependentFullName = PCD.DependentFullName
										And PCD2.DependentTypeCode = PCD.DependentTypeCode	
										And PCD2.CoverageTerminationDate Is Null)))

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Map ProductID
		*******************************************************************/
		Set @varLogMsg = 'Map ProductID'

		Update D
			Set D.ProductId = P.ConversionValue
		From DataIOPolicyCurrentDependents D    
		Inner Join mapJobVBProduct P    
			On	D.mapJobID = P.mapJobID    
			And	Case When D.SourceProductID In ('CHLDLF','ADLTLF') Then 'WL' Else D.SourceProductID End = P.ProductID    
		Where D.mapJobID = @intJobID   

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Map ProductID - Product Group
		*******************************************************************/
		Set @varLogMsg = 'Map ProductID - Product Group'

		Update D
			Set D.ProductId = P.ProductConversionValue
		From DataIOPolicyCurrentDependents D    
		Inner Join mapJobVBGroupProduct P    
			On	D.mapJobID = P.mapJobID
			And P.GroupId = D.SourceGroupId
			And	Case When D.SourceProductID In ('CHLDLF','ADLTLF') Then 'WL' Else D.SourceProductID End = P.ProductID    
		Where D.mapJobID = @intJobID   

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Mark Blank SSNs
		*******************************************************************/
		Set @varLogMsg = 'Mark Blank SSNs'

		Update PC
			Set mapErrorCode = 97
		From DataIOPolicyCurrentDependents PC
		Where	PC.mapJobID = @intJobID
			And mapErrorCode Is Null
			And (IsNull (PC.TaxPayerID,'000000000') = '000000000' or IsNull (PC.TaxPayerID,'') = '')

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Break Up Dependent Names Into First and Last
		*******************************************************************/
		Set @varLogMsg = 'Break Up Names Into First and Last'

		Update PCD
			Set	DependentFirstName = RTrim (Case
											When CharIndex (' ', Case
																	When RTrim (PCD.DependentFullName) = '' Then ''
																	Else LTrim (Right(PCD.DependentFullName, Len(PCD.DependentFullName) - CharIndex (',',PCD.DependentFullName)))
																 End) > 0 
																 Then Left(LTrim(Right(PCD.DependentFullName, Len(PCD.DependentFullName) - CharIndex(',',PCD.DependentFullName))), CharIndex(' ', LTrim(Right(PCD.DependentFullName, Len(PCD.DependentFullName) - CharIndex(',',PCD.DependentFullName)))))
																Else LTrim(Right(PCD.DependentFullName, Len(PCD.DependentFullName) - CharIndex(',',PCD.DependentFullName)))
										End),
				PCD.DependentMiddLename =	Case
												When CharIndex(' ', Case
																		When RTrim(PCD.DependentFullName) = '' Then ''
																		Else LTrim(Right(PCD.DependentFullName, Len(PCD.DependentFullName) - CharIndex(',',PCD.DependentFullName)))
																	End) > 0
																	Then Right(LTrim(Right(PCD.DependentFullName, Len(PCD.DependentFullName) - CharIndex(',',PCD.DependentFullName))), Len(LTrim(Right(PCD.DependentFullName, Len(PCD.DependentFullName) - CharIndex(',',PCD.DependentFullName)))) - CharIndex(' ', LTrim(Right(PCD.DependentFullName, Len(PCD.DependentFullName) - CharIndex(',', PCD.DependentFullName)))))
																	Else ''
											End,
				DependentLastName =	Case
										When RTrim(PCD.DependentFullName) = '' Then ''
										Else RTrim(REPLACE(PCD.DependentFullName, RTrim(', ' + LTrim(Right(PCD.DependentFullName, Len(PCD.DependentFullName) - CharIndex(',',PCD.DependentFullName)))), ''))
									End
		From DataIOPolicyCurrentDependents PCD
		Where	PCD.mapJobID = @intJobID
			And PCD.mapErrorCode Is Null

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

	End Try 
	 
	Begin Catch

		 -- Store the Error Message in the var 
		 Select @varLogMsg = @varSPName + ':Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() As VarChar) 

		/************************************************************************* 
		Log Error And Conclude Job Logging to mapDataProcessorMonitor 
		*************************************************************************/ 
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		RaisError (@varLogMsg, 16, 1) 

	End Catch
	
	Return
End
Go

Exec dba.StageToDBO
Go