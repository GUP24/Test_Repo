CREATE PROCEDURE STAGE.stp_U_TerminateCoverage
(
    	@PersonsID int, 
		@ProductsID int,
		@NextYear tinyint,
		@EventID int, 
    	@EventDate smalldatetime,
    	@AuditLogonID int
)
AS

/********************************************************************************
Procedure:		stp_U_TerminateCoverage
CAMPUS VERSION: 9.05
DATE CREATED:	3/18/2009
AUTHOR: 		Carlis Knight

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________

********************************************************************************/

declare @TerminationWaitingRule  int, @EffDate SmallDateTime, @CCD smalldatetime, 
		@CED smalldatetime, @RID int,@EndDate smalldatetime,@i int,@j int,@TableFlag int,
		@eeElectionTypeID int

Declare @tbl_terminatePersons	table(	ProductsID int,
										TerminateWaitingRuleID int,
										CoverageChangeDate smalldatetime,
										CoverageEndDate smalldatetime,
										CoverageID int,
										eeElectionTypeID int,
										TableFlag tinyint,
										ProcessOrder int identity(1,1)
									)
Set @j = 1

SET NOCOUNT ON

If (@NextYear = 0)
	BEGIN
		Insert into @tbl_terminatePersons (ProductsID,TerminateWaitingRuleID,CoverageChangeDate,CoverageEndDate,
											CoverageID,eeElectionTypeID,TableFlag)
		Select pc.ProductsID,ewc.TerminateWaitingRuleID,pc.CoverageChangeDate,pc.CoverageEndDate,pc.PersonsCoverageID,
				pc.eeElectionTypeID,1
		from PersonCoverage pc
				INNER JOIN EmployersWaitingRule ewc ON pc.ProductsID = ewc.ProductID
		Where 	pc.PersonsID = @PersonsID and
				pc.ProductsID = @ProductsID and
				(pc.CoverageEndDate IS NULL or pc.CoverageEndDate > @EventDate) and
				ewc.eeEventID = @EventID and 
				ewc.TerminateFlag = 1
				
		Insert into @tbl_terminatePersons (ProductsID,TerminateWaitingRuleID,CoverageChangeDate,CoverageEndDate,
											CoverageID,eeElectionTypeID,TableFlag)
		Select pc.ProductsID,ewc.TerminateWaitingRuleID,pc.CoverageChangeDate,pc.CoverageEndDate,pc.AppPersonRecordID,
				pc.eeElectionTypeID,2
		from AppPersonCoverage pc
				INNER JOIN EmployersWaitingRule ewc ON pc.ProductsID = ewc.ProductID
		Where 	pc.PersonsID = @PersonsID and
				pc.ProductsID = @ProductsID and
				(pc.CoverageEndDate IS NULL or pc.CoverageEndDate > @EventDate) and
				ewc.eeEventID = @EventID and 
				ewc.TerminateFlag = 1
				

		Insert into @tbl_terminatePersons (ProductsID,TerminateWaitingRuleID,CoverageChangeDate,CoverageEndDate,
											CoverageID,eeElectionTypeID,TableFlag)
		Select pc.ProductsID,ewc.TerminateWaitingRuleID,pc.CoverageChangeDate,pc.CoverageEndDate,pc.PendingPersRecordID,
				pc.eeElectionTypeID,3
		from PendingPersCoverage pc
				INNER JOIN EmployersWaitingRule ewc ON pc.ProductsID = ewc.ProductID
		Where 	pc.PersonsID = @PersonsID and
				pc.ProductsID = @ProductsID and
				(pc.CoverageEndDate IS NULL or pc.CoverageEndDate > @EventDate) and
				ewc.eeEventID = @EventID and 
				ewc.TerminateFlag = 1
	END

If (@NextYear = 1)
	BEGIN
		Insert into @tbl_terminatePersons (ProductsID,TerminateWaitingRuleID,CoverageChangeDate,CoverageEndDate,
											CoverageID,eeElectionTypeID,TableFlag)
		Select pc.ProductsID,ewc.TerminateWaitingRuleID,pc.CoverageChangeDate,pc.CoverageEndDate,pc.PersonsCoverageID,
				pc.eeElectionTypeID,4
		from NextYearPersonCoverage pc
				INNER JOIN NextYearEmployersWaitingRule ewc ON pc.ProductsID = ewc.ProductID
		Where 	pc.PersonsID = @PersonsID and
				pc.ProductsID = @ProductsID and
				(pc.CoverageEndDate IS NULL or pc.CoverageEndDate > @EventDate) and
				ewc.eeEventID = @EventID and 
				ewc.TerminateFlag = 1
		


		Insert into @tbl_terminatePersons (ProductsID,TerminateWaitingRuleID,CoverageChangeDate,CoverageEndDate,
											CoverageID,eeElectionTypeID,TableFlag)
		Select pc.ProductsID,ewc.TerminateWaitingRuleID,pc.CoverageChangeDate,pc.CoverageEndDate,pc.PersonsCoverageID,
				eeElectionTypeID,5
		from NextYearPendingPersCoverage pc
				INNER JOIN NextYearEmployersWaitingRule ewc ON pc.ProductsID = ewc.ProductID
		Where 	pc.PersonsID = @PersonsID and
				pc.ProductsID = @ProductsID and
				(pc.CoverageEndDate IS NULL or pc.CoverageEndDate > @EventDate) and
				ewc.eeEventID = @EventID and 
				ewc.TerminateFlag = 1
	END
		
Select @i = count(*) from @tbl_terminatePersons

if @i > 0
	Begin
		While @j <= @i
			Begin
				Set @EffDate = Null
				Set @EndDate  = Null
				Select @ProductsID = ProductsID,@TerminationWaitingRule = TerminateWaitingRuleID,
						@CCD = CoverageChangeDate,@CED = CoverageEndDate,@RID = CoverageID,
						@TableFlag = TableFlag,@eeElectionTypeID  = eeElectionTypeID
				from @tbl_terminatePersons Where ProcessOrder = @j
				
				exec stp_CalculateBeginandChangeDate @TerminationWaitingRule, @Eventdate, @EffDate output
				
				If (@NextYear = 1)
					BEGIN
						IF (@EffDate < (SELECT ProductPlanStartDate FROM NextYearProducts WHERE ProductsID = @ProductsID))
							SELECT	@EffDate = DateAdd(dd,-1,ProductPlanStartDate)
							FROM	NextYearProducts
							WHERE	ProductsID = @ProductsID
					END

				if ( datediff(day, @CCD, @EffDate) < 0 ) 
					Set @EndDate = @CCD
				else if ( datediff(day, @EffDate, @CCD) <= 0 ) 
					Set @EndDate = @EffDate
				If @EndDate is NOT NULL
					Begin
						If @TableFlag = 1
							Begin
								Update PersonCoverage
									Set CoverageEndDate = @EndDate,
										eeEventID = @eventID,
										EventDate = @EventDate,
										AuditLogonID = @AuditLogonID,
										CarrierTerminationDate = @EndDate,
										ProdOptCovTerminationDate= @EndDate
								Where PersonsCoverageID = @RID

								Update DependentCoverage
									Set CoverageEndDate = Case When (datediff(day, CoverageChangeDate, @EffDate)> 0) then @EndDate
																Else CoverageChangeDate 
															End,
										eeEventID = @eventID,
										EventDate = @EventDate,
										AuditLogonID = @AuditLogonID,
										CarrierTerminationDate = Case When (datediff(day, CoverageChangeDate, @EffDate)> 0) then @EndDate
																		Else CoverageChangeDate 
																	End,
										ProdOptCovTerminationDate= Case When (datediff(day, CoverageChangeDate, @EffDate)> 0) then @EndDate
																		Else CoverageChangeDate 
																	End
								Where 	PersonsCoverageID = @RID and
										eeEventID = @EventID and
										CoverageEndDate is NOT NULL

							End
						Else If @TableFlag = 2
							Begin
								Update AppPersonCoverage
									Set CoverageEndDate = @EndDate,
										eeEventID = @eventID,
										EventDate = @EventDate,
										AuditLogonID = @AuditLogonID,
										CarrierTerminationDate = @EndDate,
										ProdOptCovTerminationDate= @EndDate
								Where AppPersonRecordID = @RID

								Update AppDependentCoverage
									Set CoverageEndDate = Case When (datediff(day, CoverageChangeDate, @EffDate)> 0) then @EndDate
																Else CoverageChangeDate 
															End,
										eeEventID = @eventID,
										EventDate = @EventDate,
										AuditLogonID = @AuditLogonID,
										CarrierTerminationDate = Case When (datediff(day, CoverageChangeDate, @EffDate)> 0) then @EndDate
																		Else CoverageChangeDate 
																	End,
										ProdOptCovTerminationDate= Case When (datediff(day, CoverageChangeDate, @EffDate)> 0) then @EndDate
																		Else CoverageChangeDate 
																	End
								Where 	AppPersonRecordID = @RID and
										eeEventID = @EventID and
										CoverageEndDate is NOT NULL
							End
						Else If @TableFlag = 3
							Begin
								Update PendingPersCoverage
									Set CoverageEndDate = @EndDate,
										eeEventID = @eventID,
										EventDate = @EventDate,
										AuditLogonID = @AuditLogonID,
										CarrierTerminationDate = @EndDate,
										ProdOptCovTerminationDate= @EndDate
								Where PendingPersRecordID = @RID
							End
						Else If @TableFlag = 4
							Begin
								Update NextYearPersonCoverage
									Set CoverageEndDate = @EndDate,
										eeEventID = @eventID,
										EventDate = @EventDate,
										AuditLogonID = @AuditLogonID,
										CarrierTerminationDate = @EndDate,
										ProdOptCovTerminationDate= @EndDate
								Where PersonsCoverageID = @RID

								Update NextYearDependentCoverage
									Set CoverageEndDate = Case When (datediff(day, CoverageChangeDate, @EffDate)> 0) then @EndDate
																Else CoverageChangeDate 
															End,
										eeEventID = @eventID,
										EventDate = @EventDate,
										AuditLogonID = @AuditLogonID,
										CarrierTerminationDate = Case When (datediff(day, CoverageChangeDate, @EffDate)> 0) then @EndDate
																		Else CoverageChangeDate 
																	End,
										ProdOptCovTerminationDate= Case When (datediff(day, CoverageChangeDate, @EffDate)> 0) then @EndDate
																		Else CoverageChangeDate 
																	End
								Where 	PersonsCoverageID = @RID and
										eeEventID = @EventID and
										CoverageEndDate is NOT NULL
							End
						Else If @TableFlag = 5
							Begin
								Update NextYearPendingPersCoverage
									Set CoverageEndDate = @EndDate,
										eeEventID = @eventID,
										EventDate = @EventDate,
										AuditLogonID = @AuditLogonID,
										CarrierTerminationDate = @EndDate,
										ProdOptCovTerminationDate= @EndDate
								Where PersonsCoverageID = @RID and
										eeElectionTypeID = @eeElectionTypeID
							End
					End
			
				Set @j = @j + 1
			End
	End
