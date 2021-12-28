
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_ReTerminatePersonnew]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_ReTerminatePersonnew]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

--OK for Campus 4.0 - PK
CREATE PROCEDURE dbo.stp_ReTerminatePersonnew
(
    	@PersonsID int, 
    	@AuditLogonID int ,
		@EventID int, 
    	@EventDate smalldatetime 
)
AS

/********************************************************************************
FOR:		ReTerminatePersonnew
CAMPUS VERSION: 4.5
DATE CREATED:	[Date]
AUTHOR: 	[Author Name]

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________
06/07/02	Subhash		Procedure Encrypted
06/06/2005	YOGESH		the cobra processing is now done in the main "stp_P_PersonProfileProcessing"
						stored procedure. Commented the code in this stored procedure.
06/07/2005	yogesh		added Dependent Coverage fields to the update list	
06/07/2005	yogesh		rewrote the stored procedure to eliminate all the cursors used, cleaned up
						stored procedure
********************************************************************************/


--Select 'Reterminated'
declare @TerminationWaitingRule  int, @EffDate SmallDateTime, @ProductsID int, @CCD smalldatetime, 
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

Begin
	Set NOCOUNT ON

	Insert into @tbl_terminatePersons (ProductsID,TerminateWaitingRuleID,CoverageChangeDate,CoverageEndDate,
										CoverageID,eeElectionTypeID,TableFlag)
	Select pc.ProductsID,ewc.TerminateWaitingRuleID,pc.CoverageChangeDate,pc.CoverageEndDate,pc.PersonsCoverageID,
			pc.eeElectionTypeID,1
	from PersonCoverage pc
			INNER JOIN EmployersWaitingRule ewc ON pc.ProductsID = ewc.ProductID and ewc.eeEventID = pc.eeEventID and
													pc.EmployersID = ewc.EmployersID
	Where 	pc.PersonsID = @PersonsID and
			pc.eeEventID = @EventID and
			pc.CoverageEndDate is NOT NULL and
			ewc.TerminateFlag = 1
			
	Insert into @tbl_terminatePersons (ProductsID,TerminateWaitingRuleID,CoverageChangeDate,CoverageEndDate,
										CoverageID,eeElectionTypeID,TableFlag)
	Select pc.ProductsID,ewc.TerminateWaitingRuleID,pc.CoverageChangeDate,pc.CoverageEndDate,pc.AppPersonRecordID,
			pc.eeElectionTypeID,2
	from AppPersonCoverage pc
			INNER JOIN EmployersWaitingRule ewc ON pc.ProductsID = ewc.ProductID and ewc.eeEventID = pc.eeEventID and
													pc.EmployersID = ewc.EmployersID
	Where 	pc.PersonsID = @PersonsID and
			pc.eeEventID = @EventID and
			pc.CoverageEndDate is NOT NULL and
			ewc.TerminateFlag = 1
			

	Insert into @tbl_terminatePersons (ProductsID,TerminateWaitingRuleID,CoverageChangeDate,CoverageEndDate,
										CoverageID,eeElectionTypeID,TableFlag)
	Select pc.ProductsID,ewc.TerminateWaitingRuleID,pc.CoverageChangeDate,pc.CoverageEndDate,pc.PendingPersRecordID,
			pc.eeElectionTypeID,3
	from PendingPersCoverage pc
			INNER JOIN EmployersWaitingRule ewc ON pc.ProductsID = ewc.ProductID and ewc.eeEventID = pc.eeEventID and
													pc.EmployersID = ewc.EmployersID
	Where 	pc.PersonsID = @PersonsID and
			pc.eeEventID = @EventID and
			pc.CoverageEndDate is NOT NULL and
			ewc.TerminateFlag = 1


	Insert into @tbl_terminatePersons (ProductsID,TerminateWaitingRuleID,CoverageChangeDate,CoverageEndDate,
										CoverageID,eeElectionTypeID,TableFlag)
	Select pc.ProductsID,ewc.TerminateWaitingRuleID,pc.CoverageChangeDate,pc.CoverageEndDate,pc.PersonsCoverageID,
			pc.eeElectionTypeID,4
	from NextYearPersonCoverage pc
			INNER JOIN NextYearEmployersWaitingRule ewc ON pc.ProductsID = ewc.ProductID and ewc.eeEventID = pc.eeEventID and
													pc.EmployersID = ewc.EmployersID
	Where 	pc.PersonsID = @PersonsID and
			pc.eeEventID = @EventID and
			pc.CoverageEndDate is NOT NULL and
			ewc.TerminateFlag = 1
	


	Insert into @tbl_terminatePersons (ProductsID,TerminateWaitingRuleID,CoverageChangeDate,CoverageEndDate,
										CoverageID,eeElectionTypeID,TableFlag)
	Select pc.ProductsID,ewc.TerminateWaitingRuleID,pc.CoverageChangeDate,pc.CoverageEndDate,pc.PersonsCoverageID,
			eeElectionTypeID,5
	from NextYearPendingPersCoverage pc
			INNER JOIN NextYearEmployersWaitingRule ewc ON pc.ProductsID = ewc.ProductID and ewc.eeEventID = pc.eeEventID and
													pc.EmployersID = ewc.EmployersID
	Where 	pc.PersonsID = @PersonsID and
			pc.eeEventID = @EventID and
			pc.CoverageEndDate is NOT NULL and
			ewc.TerminateFlag = 1
		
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

End
GO
SET QUOTED_IDENTIFIER  OFF
SET ANSI_NULLS  ON 
GO
