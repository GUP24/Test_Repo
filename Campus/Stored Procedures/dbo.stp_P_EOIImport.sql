IF EXISTS (SELECT * FROM SYSOBJECTS 	WHERE ID = OBJECT_ID(N'[dbo].[stp_P_EOIImport]')  AND OBJECTPROPERTY(ID, N'IsProcedure') = 1)
	DROP PROCEDURE [dbo].[stp_P_EOIImport]
GO

SET QUOTED_IDENTIFIER  ON
SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.stp_P_EOIImport
	@EOIImportID int,
	@ReturnVal int Output
AS


/**********************************************************************************************************************************************
	--ProcedureName	: stp_P_EOIImport
		-- Purpose	: This procedure processes each EOI import record and flags it accordingly
		-- Notes	: Spec ID # 66-06
		-- Created By	: yogesh padgaokar
		-- Created On	: 6/13/2005

		-- Modifications:
	
	Date			Name			Description
{ date modified}	{ developer name} { description of the modification, include TD#\spec ID if any}
10/25/2005			yogesh			added Type also to the selection criteria. It seems that the ETSProductName for
									Employee, Spouse and Child product can be the same. The only differentiator in that case would be
									the type. This field was originally used for FastApp but now will be used by FastApp and EOI Import.
									TD 4803
8/1/2006			Subhash			Delete one pending record with the same volume (Dependency records) when the approval comes in. TD 4752
9/11/2007			Carlis			TD 7481 - Adding plane.biz VWB products
10/5/2007			Subhash			TD 7481 - Change in the spec to ignore the volumes
**********************************************************************************************************************************************/

--Begin Test Code 
/**
	declare any input\output variables used to test this procedure
	
	-- ReturnVal possible Values
		=	0 -- Not Processed
			1 -- Successfully processed
			2 -- Error in processing the record, please check the job log for further details.
			3 -- Record was not processed as it is in "PENDING" OR "MISSING INFO" status or no 
					status was provided on the inbound record

	Declare @EOIImportID int,
			@ReturnVal int
	
	Set @EOIImportID = 24

**/
-- End Test Code


--Begin Variable Declaration
Declare @SequenceNumber int,@TaxPayerID char(11),@Type varchar(255),@LastName varchar(100),@FirstName varchar(100),
		@ProductName varchar(100),@Status varchar(20),@EffectiveDate smalldatetime,@TotalVolume decimal(18,4),
		@StatusAction smalldatetime,@EmployersID int,@eeApprovalFlagID int,@ApprovedBy int,
		@RejectionReason varchar(100),@cyEffDate smalldatetime,@cyVolume decimal(18,4),@cyRecordID int,
		@nyEffDate smalldatetime,@nyVolume int,@nyRecordID int,@PersonsID int,
		@nyeeElectionTypeID int,@ProductsID int,@DependentCheckFlag int, 
		@DpProductsID int, @cyDpRecID int, @cyDpVolume decimal(18,0), @nyDpRecID int, @nyDpVolume decimal(18,0)
--End Variable Declaration


-- Begin Variable Initialization
Set @SequenceNumber = 0
Set @ReturnVal = 0
Set @ApprovedBy = -8
-- End Variable Initialization
BEGIN
	SET NOCOUNT ON

	Select 	@TaxPayerID = TaxPayerID,@Type = UPPER(Type),
			@LastName = LastName,@FirstName = FirstName,
			@ProductName = UPPER(ProductName),@Status = UPPER(Status),
			@EffectiveDate = EffectiveDate,@TotalVolume = TotalVolume,
			@StatusAction = StatusAction,@EmployersID = ClientID 
	from CampusEOIImport 
	Where EOIImportID = @EOIImportID
	
	Delete from CampusEOIImportJobLog Where EOIImportID = @EOIImportID

	If @Status = 'APPROVED'
		Begin
			Set @eeApprovalFlagID = 1
		End
	Else If @Status = 'DECLINED'
		Begin
			Set @eeApprovalFlagID = 4
			Set @RejectionReason = 'Declined in Underwriting'
		End
	Else If @Status = 'CLOSED'
		Begin
			Set @eeApprovalFlagID = 4
			Set @RejectionReason = 'Requested information not provided'
		End
	Else If @Status = 'PENDING' OR len(@Status) = 0 OR @Status = 'MISSING INFO'
		Begin
			Set @ReturnVal = 3
			goto EndResult
		End

	If NOT EXISTS (Select * from Employers Where EmployersID = isnull(@EmployersID,0))
		Begin
			Set @SequenceNumber = @SequenceNumber + 1
			Insert into CampusEOIImportJobLog(EOIImportID,SequenceNumber,ErrorMessage,AuditLogonID)
			Values(@EOIImportID,@SequenceNumber,'Invalid ClientID -- not on Campus',-8)
			Set @ReturnVal = 2
			goto EndResult
		End
	
	If NOT EXISTS (Select * from Persons Where SSN = isnull(@TaxPayerID,'') and employersID = @EmployersID)
		Begin
			Set @SequenceNumber = @SequenceNumber + 1
			Insert into CampusEOIImportJobLog(EOIImportID,SequenceNumber,ErrorMessage,AuditLogonID)
			Values(@EOIImportID,@SequenceNumber,'Invalid Taxpayer ID -- not on Campus',-8)
			Set @ReturnVal = 2
			goto EndResult
		End
	Else
		Begin
			Select @PersonsID = PersonsID from Persons Where SSN = isnull(@TaxPayerID,'') and employersID = @EmployersID
			
			If @PersonsID is NULL or @PersonsID = 0
				Begin
					Set @SequenceNumber = @SequenceNumber + 1
					Insert into CampusEOIImportJobLog(EOIImportID,SequenceNumber,ErrorMessage,AuditLogonID)
					Values(@EOIImportID,@SequenceNumber,'The Taxpayer ID does not match with the Client Information provided',-8)
					Set @ReturnVal = 2
					goto EndResult
				End
		End

	If @Type NOT IN ('EE','SP','CH', 'LTD', 'STD')
		Begin
			Set @SequenceNumber = @SequenceNumber + 1
			Insert into CampusEOIImportJobLog(EOIImportID,SequenceNumber,ErrorMessage,AuditLogonID)
			Values(@EOIImportID,@SequenceNumber,'Type specified on the import record is incorrect',-8)
			Set @ReturnVal = 2
			goto EndResult
		End


	--Select ' Data Present',@EmployersID,@ProductName,@PersonsID,@EffectiveDate

	
	Select 	@cyEffDate = CoverageChangeDate,
			@cyVolume = Volume ,
			@cyRecordID = PendingPersRecordID,
			@ProductsID = pps.ProductsID,
			@DependentCheckFlag = p.DependentCheckFlag
	from PendingPersCoverage pps
		INNER JOIN Products p ON pps.ProductsID = p.ProductsID
	Where 	pps.EmployersID = @EmployersID and
			UPPER(p.ETSProductName) = @ProductName and
			p.FastAppProductType = Case When (@Type = 'EE') then 1
										When (@Type = 'SP') then 2
										When (@Type = 'CH') then 3
										When (@Type = 'LTD')then 4
										When (@Type = 'STD')then 5
									End and
			pps.PersonsID = @PersonsID and
			pps.CoverageEndDate is NULL AND
			((@EffectiveDate between p.ProductPlanStartDate and p.ProductPlanEndDate and @eeApprovalFlagID = 1) OR (@eeApprovalFlagID = 4))
			and eeElectionTypeID != 16
	--Select ' CY Effective Date', @cyEffDate	

	If @cyEffDate is NULL		
		Begin
		
			Select 	@nyEffDate = CoverageChangeDate,
					@nyVolume = Volume ,
					@nyRecordID = PersonsCoverageID,
					@nyeeElectionTypeID = eeElectionTypeID,
					@ProductsID = pps.ProductsID,
					@DependentCheckFlag = p.DependentCheckFlag
			from NextYearPendingPersCoverage pps
				INNER JOIN NextYearProducts p ON pps.ProductsID = p.ProductsID
			Where 	pps.EmployersID = @EmployersID and
					UPPER(p.ETSProductName) = @ProductName and
					p.FastAppProductType = Case When (@Type = 'EE') then 1
												When (@Type = 'SP') then 2
												When (@Type = 'CH') then 3
												When (@Type = 'LTD')then 4
												When (@Type = 'STD')then 5
											End and
					pps.PersonsID = @PersonsID and
					pps.CoverageEndDate is NULL AND
					((@EffectiveDate between p.ProductPlanStartDate and p.ProductPlanEndDate and @eeApprovalFlagID = 1) OR (@eeApprovalFlagID = 4))
					and eeElectionTypeID != 16
			
			--Select 'NY Effective Date', @nyEffDate
			If @nyEffDate is NOT NULL
				Begin
					If @eeApprovalFlagID = 1
						Begin
							
							If @EffectiveDate < @nyEffDate 
								Begin
									Set @SequenceNumber = @SequenceNumber + 1
									Insert into CampusEOIImportJobLog(EOIImportID,SequenceNumber,ErrorMessage,AuditLogonID)
									Values(@EOIImportID,@SequenceNumber,'Eff Date less than Campus pending EOI effective date, retaining effective date present on Campus.',-8)
									Set @EffectiveDate = @nyEffDate
--									Set @ReturnVal = 1
								End
							/*
							If @TotalVolume < @nyVolume
								Begin
									Set @SequenceNumber = @SequenceNumber + 1
									Insert into CampusEOIImportJobLog(EOIImportID,SequenceNumber,ErrorMessage,AuditLogonID)
									Values(@EOIImportID,@SequenceNumber,'The Tot Vol approved is less than the Campus enrollment coverage volume.',-8)
									Set @ReturnVal = 2
								End
							*/
							
							If Exists (Select * from NextYearPendingPersCoverage pps
											INNER JOIN NextYearDependencyProducts dp ON pps.ProductsID = dp.PrimaryProductID
											INNER JOIN NextYearPendingPersCoverage pps1 ON pps1.ProductsID = dp.DependencyProductID
										Where 
											dp.DependencyPercentage > 0 and 
											pps.PersonsID  = @PersonsID and
											pps.ProductsID = @ProductsID and 
											pps.PersonsID = pps1.PersonsID and 
											pps1.CoverageEndDate is NULL AND
											pps.CoverageEndDate is NULL
										)
								Begin
									If Not (select Count(*) from NextYearPendingPersCoverage Where PersonsID = @PersonsID and ProductsID = @ProductsID and Volume = @nyVolume and PersonsCoverageID = @nyRecordID) = 2
									Begin
										Set @SequenceNumber = @SequenceNumber + 1
										Insert into CampusEOIImportJobLog(EOIImportID,SequenceNumber,ErrorMessage,AuditLogonID)
										Values(@EOIImportID,@SequenceNumber,'Parent EOI election needs to be approved before this election can be approved.',-8)
										Set @ReturnVal = 2
									End
								End
						End

					--Select 'Data Status', @ReturnVal

					If @eeApprovalFlagID in (1,4) and @ReturnVal != 2
						Begin
							/*
							If @TotalVolume > @nyVolume and @eeApprovalFlagID = 1
								Begin
									Set @SequenceNumber = @SequenceNumber + 1
									Insert into CampusEOIImportJobLog(EOIImportID,SequenceNumber,ErrorMessage,AuditLogonID)
									Values(@EOIImportID,@SequenceNumber,'The Tot Vol approved is greater than the Campus enrollment coverage volume. This record has been processed',-8)
								End
							*/
							If @eeApprovalFlagID = 1 AND
								Exists (select * from NextYearPendingPersCoverage Where PersonsID = @PersonsID and ProductsID = @ProductsID and Volume = @nyVolume and PersonsCoverageID = @nyRecordID and eeElectionTypeID != @nyeeElectionTypeID)
							Begin
								Delete from NextYearPendingPersCoverage Where PersonsID = @PersonsID and ProductsID = @ProductsID and Volume = @nyVolume and PersonsCoverageID = @nyRecordID and eeElectionTypeID = @nyeeElectionTypeID
							End
							Else
							Begin
								Update NextYearPendingPersCoverage
								Set eeApprovalFlagID = @eeApprovalFlagID,
									ApprovedBy = @ApprovedBy,
									ApprovalDate = Case when (@eeApprovalFlagID = 1) then getdate() Else Null End,
									RejectionReason = @RejectionReason,
									CoverageBeginDate = Case When (CoverageBeginDate = CoverageChangeDate and @eeApprovalFlagID = 1) then @EffectiveDate Else
																								CoverageBeginDate End,
									CoverageChangeDate = Case When @eeApprovalFlagID  = 1 then @EffectiveDate Else CoverageChangeDate End,
									CoverageCostChangeDate = Case When (CoverageCostChangeDate = CoverageChangeDate and @eeApprovalFlagID = 1) then @EffectiveDate Else
															CoverageCostChangeDate End,
									CarrierStartDate  =	Case When (CarrierStartDate = CoverageChangeDate and @eeApprovalFlagID = 1) then @EffectiveDate Else
															CarrierStartDate End,					
									ProductStartDate = Case When (ProductStartDate = CoverageChangeDate and @eeApprovalFlagID = 1) then @EffectiveDate Else
															ProductStartDate End					
								Where PersonsCoverageID = @nyRecordID and eeElectionTypeID= @nyeeElectionTypeID
							End
							
							Set @ReturnVal = 1
						
							If Exists (Select * from NextYearDependencyProducts dp 
													INNER JOIN NextYearPendingPersCoverage pps1 ON pps1.ProductsID = dp.PrimaryProductID
											Where
												pps1.PersonsID  = @PersonsID and
												dp.DependencyProductID = @ProductsID and 
												pps1.CoverageEndDate is NULL 
										)
							Begin

								Select @DpProductsID = dp2.PrimaryProductID, @nyDpRecID = pps2.PersonsCoverageID, @nyDpVolume = pps2.Volume
								from NextYearDependencyProducts dp2 Inner Join NextYearPendingPersCoverage pps2 ON pps2.ProductsID = dp2.PrimaryProductID
								Where 	pps2.PersonsID = @PersonsID and
									dp2.DependencyProductID = @ProductsID and
									pps2.CoverageEndDate Is NULL and 
									pps2.eeElectionTypeID = 16
									
								If @eeApprovalFlagID = 1 AND
									Exists (select * from NextYearPendingPersCoverage Where PersonsID = @PersonsID and ProductsID = @DpProductsID and Volume = @nyDpVolume and PersonsCoverageID = @nyDpRecID and eeElectionTypeID = 16)
								Begin
									Delete from NextYearPendingPersCoverage Where PersonsCoverageID = @nyDpRecID and eeElectionTypeID = 1
								End

								Update pps
									Set eeApprovalFlagID = @eeApprovalFlagID,
										ApprovedBy = @ApprovedBy,
										ApprovalDate = Case when (@eeApprovalFlagID = 1) then getdate() Else Null End,
										RejectionReason = Case When (@eeApprovalFlagID = 4) then 'Dependent enrollment was rejected.' Else null End,
										CoverageBeginDate = Case When (CoverageBeginDate = CoverageChangeDate and @eeApprovalFlagID = 1) then @EffectiveDate Else
																CoverageBeginDate End,
										CoverageChangeDate = Case When @eeApprovalFlagID = 1 Then @EffectiveDate Else CoverageChangeDate End,
										CoverageCostChangeDate = Case When (CoverageCostChangeDate = CoverageChangeDate and @eeApprovalFlagID = 1) then @EffectiveDate Else
																CoverageCostChangeDate End,
										CarrierStartDate  =	Case When (CarrierStartDate = CoverageChangeDate and @eeApprovalFlagID = 1) then @EffectiveDate Else
																CarrierStartDate End,					
										ProductStartDate = Case When (ProductStartDate = CoverageChangeDate and @eeApprovalFlagID = 1) then @EffectiveDate Else
																ProductStartDate End					
								from NextYearPendingPersCoverage pps 
										INNER JOIN NextYearDependencyProducts dp ON pps.ProductsID = dp.PrimaryProductID
								Where	pps.PersonsID  = @PersonsID and
										dp.DependencyProductID = @ProductsID and 
										pps.CoverageEndDate is NULL and
										pps.eeElectionTypeID = Case When @eeApprovalFlagID = 1 Then 16 Else pps.eeElectionTypeID End
							End
						
						End
								
				End
			Else
				Begin
					Set @SequenceNumber = @SequenceNumber + 1
					Insert into CampusEOIImportJobLog(EOIImportID,SequenceNumber,ErrorMessage,AuditLogonID)
					Values(@EOIImportID,@SequenceNumber,'Pending EOI enrollment not found; may have been previously approved or rejected.',-8)
					Set @ReturnVal = 2
					goto EndResult
				End
		
		End
	Else
		Begin
			If @eeApprovalFlagID = 1
				Begin
				
					If @EffectiveDate < @cyEffDate 
						Begin
							Set @SequenceNumber = @SequenceNumber + 1
							Insert into CampusEOIImportJobLog(EOIImportID,SequenceNumber,ErrorMessage,AuditLogonID)
							Values(@EOIImportID,@SequenceNumber,'Eff Date less than Campus pending EOI effective date, retaining effective date from the Campus.',-8)
							Set @EffectiveDate = @cyEffDate
--							Set @ReturnVal = 1
						End
					/*
					If @TotalVolume < @cyVolume
						Begin
							Set @SequenceNumber = @SequenceNumber + 1
							Insert into CampusEOIImportJobLog(EOIImportID,SequenceNumber,ErrorMessage,AuditLogonID)
							Values(@EOIImportID,@SequenceNumber,'The Tot Vol approved is less than the Campus enrollment coverage volume.',-8)
							Set @ReturnVal = 2
						End
					*/
					If Exists(Select * from PendingPersCoverage pps
									INNER JOIN DependencyProducts dp ON pps.ProductsID = dp.PrimaryProductID
									INNER JOIN PendingPersCoverage pps1 ON pps1.ProductsID = dp.DependencyProductID
								Where 
									dp.DependencyPercentage > 0 and 								
									pps.PersonsID  = @PersonsID and
									pps.ProductsID = @ProductsID and 
									pps.PersonsID = pps1.PersonsID and 
									pps1.CoverageEndDate is NULL AND
									pps.CoverageEndDate is NULL
								) 
						Begin

							If Not (Select Count(*) from PendingPersCoverage Where PersonsID = @PersonsID and ProductsID = @ProductsID and Volume = @cyVolume) = 2
							Begin
								Set @SequenceNumber = @SequenceNumber + 1
								Insert into CampusEOIImportJobLog(EOIImportID,SequenceNumber,ErrorMessage,AuditLogonID)
								Values(@EOIImportID,@SequenceNumber,'Parent EOI election needs to be approved before this election can be approved.',-8)
								Set @ReturnVal = 2
							End
						End		
				End
			--Select ' Data confirms to requirements'
			
			If @eeApprovalFlagID in (1,4) and @ReturnVal != 2
				Begin
					/*
					If @TotalVolume > @cyVolume and @eeApprovalFlagID = 1
						Begin
							Set @SequenceNumber = @SequenceNumber + 1
							Insert into CampusEOIImportJobLog(EOIImportID,SequenceNumber,ErrorMessage,AuditLogonID)
							Values(@EOIImportID,@SequenceNumber,'The Tot Vol approved is greater than the Campus enrollment coverage volume. This record has been processed',-8)
						End
					*/
					If @eeApprovalFlagID = 1 AND
						Exists (select * from PendingPersCoverage Where PersonsID = @PersonsID and ProductsID = @ProductsID and Volume = @cyVolume and PendingPersRecordID != @cyRecordID)
					Begin
						Delete from PendingPersCoverage Where PersonsID = @PersonsID and ProductsID = @ProductsID and Volume = @cyVolume and PendingPersRecordID = @cyRecordID
					End
					Else
					Begin
						Update PendingPersCoverage
						Set eeApprovalFlagID = @eeApprovalFlagID,
							ApprovedBy = @ApprovedBy,
							ApprovalDate = Case when (@eeApprovalFlagID = 1) then getdate() Else Null End,
							RejectionReason = @RejectionReason,
							CoverageBeginDate = Case When (CoverageBeginDate = CoverageChangeDate and @eeApprovalFlagID = 1) then @EffectiveDate Else
													CoverageBeginDate End,
							CoverageChangeDate = Case When @eeApprovalFlagID = 1 Then @EffectiveDate Else CoverageChangeDate End,
							CoverageCostChangeDate = Case When (CoverageCostChangeDate = CoverageChangeDate and @eeApprovalFlagID = 1) then @EffectiveDate Else
													CoverageCostChangeDate End,
							CarrierStartDate  =	Case When (CarrierStartDate = CoverageChangeDate and @eeApprovalFlagID = 1) then @EffectiveDate Else
													CarrierStartDate End,					
							ProductStartDate = Case When (ProductStartDate = CoverageChangeDate and @eeApprovalFlagID = 1) then @EffectiveDate Else
													ProductStartDate End					
						Where PendingPersRecordID = @cyRecordID
					End
					
					Set @ReturnVal = 1
					
					-- If there is any dependeny EOI records that are present in the database , reject/approve them
					-- as the parent election has been rejected/approved.
					If Exists (Select * from DependencyProducts dp 
											INNER JOIN PendingPersCoverage pps1 ON pps1.ProductsID = dp.PrimaryProductID
									Where
										pps1.PersonsID  = @PersonsID and
										dp.DependencyProductID = @ProductsID and 
										pps1.CoverageEndDate is NULL 
								)
						Begin
							Select @DpProductsID = dp2.PrimaryProductID, @cyDpRecID = pps2.PendingPersRecordID, @cyDpVolume = pps2.Volume
							from DependencyProducts dp2 Inner Join PendingPersCoverage pps2 ON pps2.ProductsID = dp2.PrimaryProductID
							Where 	pps2.PersonsID = @PersonsID and
								dp2.DependencyProductID = @ProductsID and
								pps2.CoverageEndDate Is NULL and 
								pps2.eeElectionTypeID = 16
								
							If @eeApprovalFlagID = 1 AND
								Exists (select * from PendingPersCoverage Where PersonsID = @PersonsID and ProductsID = @DpProductsID and Volume = @cyDpVolume and PendingPersRecordID != @cyDpRecID)
							Begin
								Delete from PendingPersCoverage Where PendingPersRecordID = @cyDpRecID
							End
							
							Update pps
							Set eeApprovalFlagID = @eeApprovalFlagID,
								ApprovedBy = @ApprovedBy,
								ApprovalDate = Case when (@eeApprovalFlagID = 1) then getdate() Else Null End,
								RejectionReason = Case When (@eeApprovalFlagID = 4) then 'Dependent enrollment was rejected.' Else null End,
								CoverageBeginDate = Case When (CoverageBeginDate = CoverageChangeDate and @eeApprovalFlagID = 1) then @EffectiveDate Else
														CoverageBeginDate End,
								CoverageChangeDate = Case When @eeApprovalFlagID = 1 Then @EffectiveDate Else CoverageChangeDate End,
								CoverageCostChangeDate = Case When (CoverageCostChangeDate = CoverageChangeDate and @eeApprovalFlagID = 1) then @EffectiveDate Else
														CoverageCostChangeDate End,
								CarrierStartDate  =	Case When (CarrierStartDate = CoverageChangeDate and @eeApprovalFlagID = 1) then @EffectiveDate Else
														CarrierStartDate End,					
								ProductStartDate = Case When (ProductStartDate = CoverageChangeDate and @eeApprovalFlagID = 1) then @EffectiveDate Else
														ProductStartDate End					
							from PendingPersCoverage pps 
								INNER JOIN DependencyProducts dp ON pps.ProductsID = dp.PrimaryProductID
							Where	pps.PersonsID  = @PersonsID and
								dp.DependencyProductID = @ProductsID and 
								pps.CoverageEndDate is NULL and
								pps.eeElectionTypeID = Case When (@eeApprovalFlagID = 1) Then 16 Else pps.eeElectionTypeID End
							
						End
				End
		End
		
EndResult:
	Update CampusEOIImport
		Set ProcessFlag = @ReturnVal
	Where EOIImportID = @EOIImportID
	--print @ReturnVal
END
SET QUOTED_IDENTIFIER  OFF
SET ANSI_NULLS  ON 
GO
