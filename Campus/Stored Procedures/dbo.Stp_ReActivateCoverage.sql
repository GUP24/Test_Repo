if exists (select * from sysobjects where id = object_id(N'[dbo].[Stp_ReActivateCoverage]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Stp_ReActivateCoverage]
GO
SET QUOTED_IDENTIFIER  OFF
SET ANSI_NULLS  ON 
GO
/********************************************************************************
FOR:		dbo.Stp_ReActivateCoverage
CAMPUS VERSION: 4.5
DATE CREATED:	01/06/2002
AUTHOR: 	Pradeep Kumar

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________
06/07/02	Subhash		Procedure Encrypted
02/12/2004	yogesh			added flex related changes to the procedure
03/19/2004	Subhash		Eligibility check done before reactivating coverages TD#140
04/27/2005	yogesh			consolidated 8 cursors into lesser number for maintainability
********************************************************************************/
CREATE PROCEDURE dbo.Stp_ReActivateCoverage 
(
	@PersonsID int, 
	@Old_EventID int, 
	@EventsID int, 
	@Eventdate smalldatetime, 
	@AuditLogonID int
)

AS
/**
Declare	@PersonsID int, 
	@Old_EventID int, 
	@EventsID int, 
	@Eventdate smalldatetime, 
	@AuditLogonID int

Set @PersonsID= 1774
Set @Old_EventID = 36
Set @EventsID = 40
Set @EventDate = '5/9/2005'
Set @AuditLogonID = -33
**/
--select "@Old_EventID", @Old_EventID, "@EventsID", @EventsID, "@Eventdate", @Eventdate
Declare 	@ProductsID int, @OptionsID int,@RecordCount int,@j int,@CoverageID int,
		@ClassID int, @EmployersID int, @BenEligibleFlag int,@Today smalldatetime,
		@eeElectionTypeID int,@TableFlag tinyint,@CreditProcessFlag tinyint

Declare @tbl_CoverageRecords table (	CoverageID int,eeElectionTypeID int, ProductsID int,OptionsID int,EmployersID int,
					TableFlag tinyint,CreditProcessFlag tinyint,PersonsID int,
					ProcessFlag int identity(1,1))

set @Today = convert(varchar,getdate(),101)
Set @j  = 1
	SET NOCOUNT ON
Begin

	Insert into @tbl_CoverageRecords (CoverageID,eeElectionTypeID,ProductsID,OptionsID,EmployersID,TableFlag,CreditProcessFlag,PersonsID)
	Select PersonsCoverageID,eeElectionTypeID,ProductsID,OptionsID,EmployersID,1,0,PersonsID
	 from PersonCoverage 
	 Where 	PersonsID = @PersonsID and
			eeEventID = @Old_EventID

	Insert into @tbl_CoverageRecords (CoverageID,eeElectionTypeID,ProductsID,OptionsID,EmployersID,TableFlag,CreditProcessFlag,PersonsID)
	Select AppPersonRecordID,eeElectionTypeID,ProductsID,OptionsID,EmployersID,2,0,PersonsID
	from AppPersonCoverage
	 Where 	PersonsID = @PersonsID and
			eeEventID = @Old_EventID

	Insert into @tbl_CoverageRecords (CoverageID,eeElectionTypeID,ProductsID,OptionsID,EmployersID,TableFlag,CreditProcessFlag,PersonsID)
	Select PendingPersRecordID,eeElectionTypeID,ProductsID,OptionsID,EmployersID,3,0,PersonsID
	from PendingPersCoverage
	Where	PersonsID = @PersonsID and
			eeEventID = @Old_EventID

	Insert into @tbl_CoverageRecords (CoverageID,eeElectionTypeID,ProductsID,OptionsID,EmployersID,TableFlag,CreditProcessFlag,PersonsID)
	Select PersonsCoverageID,eeElectionTypeID,ProductsID,OptionsID,EmployersID,4,0,PersonsID
	from NextYearPersonCoverage 
	Where	PersonsID = @PersonsID and
			eeEventID = @Old_EventID

	Insert into @tbl_CoverageRecords (CoverageID,eeElectionTypeID,ProductsID,OptionsID,EmployersID,TableFlag,CreditProcessFlag,PersonsID)
	Select PersonsCoverageID,eeElectionTypeID,ProductsID,OptionsID,EmployersID,5,0,PersonsID
	from NextYearPendingPersCoverage
	Where	PersonsID = @PersonsID and
			eeEventID = @Old_EventID

	Select * from @tbl_CoverageRecords
	Select @RecordCount = count(*) from @tbl_CoverageRecords

	If @RecordCount > 0
		Begin
			While @j <= @RecordCount
				Begin
					Set @BenEligibleFlag = 0
					Select 	@CoverageID = CoverageID,@eeElectionTypeID = eeElectionTypeID,@EmployersID = EmployersID,
							@ProductsID = ProductsID,@OptionsID = OptionsID,@TableFlag = TableFlag,
							@CreditProcessFlag  = CreditProcessFlag
					From @tbl_CoverageRecords WHere ProcessFlag = @j
					
					
					-- CHECKING ELIGIBILITY FOR THE PRODUCT & OPTION UNDER CONSIDERATION
					If @TableFlag in (1,2,3)
						exec stp_CheckProdOptionEligibility @PersonsID, @ProductsID, @OptionsID, 0, @EmployersID, @EventsID, @Today, 0, @BenEligibleFlag OUTPUT
					Else
						exec stp_CheckProdOptionEligibility @PersonsID, @ProductsID, @OptionsID, 0, @EmployersID, @EventsID, @Today, 1, @BenEligibleFlag OUTPUT
					
					-- REACTIVATING COVERAGES BASED ON TABLE FLAG
					If @BenEligibleFlag = 1
						Begin
							If @TableFlag = 1
								Begin
									Update PersonCoverage 
										set	CoverageEndDate = null, 
											CarrierTerminationDate = Null, 
											ProdOptCovTerminationdate = Null, 
											eeEventID = @EventsID, 
											EventDate = @EventDate, 	
											AuditLogonID = @AuditLogonID 
									where PersonsCoverageID = @CoverageID

									Update  DependentCoverage
										set	CoverageEndDate = Null, 
											eeEventID = @EventsID, 
											EventDate = @EventDate,
											CarrierTerminationDate = Null,
											ProdOptCovTerminationDate = Null,
											AuditLogonID = @AuditLogonID 
									Where PersonsCoverageID = @CoverageID and eeEventID = @Old_EventID
								End
							Else If @TableFlag = 2
								Begin
									Update AppPersonCoverage 
										set	CoverageEndDate = null, 
											CarrierTerminationDate = Null, 
											ProdOptCovTerminationdate = Null, 
											eeEventID = @EventsID, 
											EventDate = @EventDate, 	
											AuditLogonID = @AuditLogonID 
									where AppPersonRecordID = @CoverageID

									Update AppDependentCoverage
										set	CoverageEndDate = Null, 
											eeEventID = @EventsID, 
											EventDate = @EventDate,
											CarrierTerminationDate = Null,
											ProdOptCovTerminationDate = Null,
											AuditLogonID = @AuditLogonID 
									Where AppPersonRecordID = @CoverageID and eeEventID = @Old_EventID
								End
							Else If @TableFlag = 3
								Begin
									Update PendingPersCoverage 
										set	CoverageEndDate = null, 
											CarrierTerminationDate = Null, 
											ProdOptCovTerminationdate = Null, 
											eeEventID = @EventsID, 
											EventDate = @EventDate, 	
											AuditLogonID = @AuditLogonID 
									where PendingPersRecordID = @CoverageID
								End
							Else If @TableFlag = 4
								Begin
									Update NextYearPersonCoverage 
										set	CoverageEndDate = null, 
											CarrierTerminationDate = Null, 
											ProdOptCovTerminationdate = Null, 
											eeEventID = @EventsID, 
											EventDate = @EventDate, 	
											AuditLogonID = @AuditLogonID 
									where PersonsCoverageID = @CoverageID

									Update  NextYearDependentCoverage
										set	CoverageEndDate = Null, 
											eeEventID = @EventsID, 
											EventDate = @EventDate,
											CarrierTerminationDate = Null,
											ProdOptCovTerminationDate = Null,
											AuditLogonID = @AuditLogonID 
									Where PersonsCoverageID = @CoverageID and eeEventID = @Old_EventID
								End
							Else If @TableFlag = 5 
								Begin
									Update NextYearPendingPersCoverage 
										set	CoverageEndDate = null, 
											CarrierTerminationDate = Null, 
											ProdOptCovTerminationdate = Null, 
											eeEventID = @EventsID, 
											EventDate = @EventDate, 	
											AuditLogonID = @AuditLogonID 
									where 	PersonsCoverageID = @CoverageID and
											eeElectionTypeID = @eeElectionTypeID
								End
						End
					

					-- FLEX CREDIT CY PROCESSING
					if @TableFlag in (1,2) and @CreditProcessFlag = 0
						Begin
							If Exists (Select *
										from Persons p	
												INNER JOIN Employers e ON p.EmployersID =e.EmployersID
												INNER JOIN Products pr ON e.EmployersID = pr.EmployersID
										Where 	p.PersonsID = @PersonsID and 
												e.FlexCreditUsageFlag  in (2,3) and 
												e.FlexUpdateFlag > 0 and 
												e.FlexSysProcessFlag  = 2 and 
												(pr.EarnCreditsFlag = 1 OR pr.AllocateCreditsFlag = 1)
									)
								Exec stp_RebalanceCredits 0,0,@EmployersID,@PersonsID						
								
							Update @tbl_CoverageRecords
								Set @CreditProcessFlag = 1
							Where 	EmployersID = @EmployersID and
									PersonsID = @PersonsID and
									TableFlag in (1,2,3)
						End
					
					-- FLEX CREDIT NY PROCESSING
					If @TableFlag  = 4 and @CreditProcessFlag = 0
						Begin
							if Exists (Select * 
										from Persons p 
												INNER JOIN Employers e ON p.EmployersID = e.EmployersID
												INNER JOIN NextYearProducts pr ON pr.EmployersID = e.EmployersID 
										Where 	p.PersonsID = @PersonsID and 
												e.FlexCreditUsageFlag  in (2,3) and 
												e.FlexUpdateFlag > 0 and 
												e.FlexSysProcessFlag  = 2 and 
												(pr.EarnCreditsFlag = 1 OR pr.AllocateCreditsFlag = 1)
									)
								Exec stp_RebalanceCredits 0,1,@EmployersID,@PersonsID
								
							Update @tbl_CoverageRecords
								Set @CreditProcessFlag = 1
							Where 	EmployersID = @EmployersID and
									PersonsID = @PersonsID and
									TableFlag in (4,5)
						End
					
					-- COBRA PROCESSING
					If exists (Select * 
								from PersonDependentCobraCoverage 
								Where 	PersonsID = @PersonsID and 
										SendStatusFlag = 0 and
										RecordStatusFlag = 0
							) AND @TableFlag in (1,2)
						Exec STP_ProcessCOBRAForPersonAndDependent 	@PersonsID, 0,@Today, 
																			@AuditLogonID, 0,0,0, 0, @ProductsID,2
																			
					Set @j = @j + 1
				End

		End
End
GO
SET QUOTED_IDENTIFIER  OFF
SET ANSI_NULLS  ON 
GO
