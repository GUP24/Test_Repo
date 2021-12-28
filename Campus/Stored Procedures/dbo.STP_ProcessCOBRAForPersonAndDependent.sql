
if exists (select * from sysobjects where id = object_id(N'[dbo].[STP_ProcessCOBRAForPersonAndDependent]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[STP_ProcessCOBRAForPersonAndDependent]
GO

SET QUOTED_IDENTIFIER  OFF
SET ANSI_NULLS  ON
GO
/********************************************************************************
FOR:		ProcessCOBRAForPersonAndDependent
CAMPUS VERSION: 4.5
DATE CREATED:	[Date]
AUTHOR: 	[Author Name]

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________
06/07/02	Subhash		Procedure Encrypted
07/01/2002	Srikanth	Removed Temp Table and modified accordingly
02/21/2005	yogesh		exclude opt out elections for COBRA processing
06/07/2005	yogesh		in case a productsID is passed to the stored procedure,
						it should process the record.
06/15/2005	yogesh		In case a person is reterminated , the associated dependent
						coverage records would create a COBRA record, we need to ensure
						that any existing cobra records (that have not been sent)  for 
						those dependents are marked for "Do Not Send".
06/29/2006	R. Collins	Removed Cursor and replaced with Temp Table/While loop TD 6033/Release 7.33729
********************************************************************************/
CREATE PROCEDURE dbo.STP_ProcessCOBRAForPersonAndDependent
(
	@PersonsID int,
	@EventID int,
	@EventDate smalldatetime,
	@AuditLogonID int,
	@ProcessFlag int,
	@DependentsID int = 0,
	@OptionsID int = 0,
	@CoverageLevelsID int = 0,
	@ProductsID int = 0,
	@StatusFlag tinyint = 0,
	@CoverageEndDate smalldatetime = NULL
)

As
/**
Declare

@PersonsID int,
@EventID int,
@EventDate smalldatetime,
@AuditLogonID int,
@ProcessFlag int,
@DependentsID int ,
@OptionsID int ,
@CoverageLevelsID int ,
@ProductsID int ,
@StatusFlag tinyint,
@CoverageEndDate smalldatetime



Set @PersonsID = 210895
Set @EventID = 36
Set @EventDate = '5/1/2005'
Set @AuditLogonID = -33
Set @ProcessFlag = 0
--Set @DependentsID = 0
--Set @OptionsID = 20
--Set @CoverageLevelsID = 1
--Set @ProductsID = 9
--Set @StatusFlag = 0
--Set 
**/

/**
ProcessFlag			
	= 0 -- Person Termination (Person and Dependent for all Products)
	= 1 -- Dependent COBRA Processing
	= 2 -- Class Change Processing (Person and Dependent for particular product)

RecordStatusFlag	
	= 0 -- Send
	= 1 -- Do not send
	= 2 -- Waiting for QLE Approval

SendStatusFlag		
	= 0 -- Not Sent
	= 1 -- Sent

StatusFlag			
	= 0 -- Standard Processing
	= 1 -- Reactivating a dependent and hence any COBRA record that needs to go out need not be sent.
	= 2 -- Reactivating Person so any person or dependent COBRA record that has not been sent should not be sent out

**/

Set NOCOUNT ON

Declare @EmployersID int, @CobraFlag int, @AppPersonRecordID int, @PersonsCoverageID int, 
	@TerminationWaitingRuleID int, @EffDate smalldatetime,@ProdCobraFlag int,
	@OptOutFlag int, @RecordStatusFlag INT, @ProofRequired int,
	@eeIRSEventID int,@eeClassID int
	



Begin

	If @StatusFlag in (1,2) --- Update any exisitng Cobra record to "Do not Send" status as the dependent/person has just got an enrollment
		Begin
			Update pdcc
				Set	pdcc.RecordStatusFlag = 1,
					pdcc.AuditLogonID = @AuditLogonID
			from PersonDependentCobraCoverage pdcc
			Where 	pdcc.PersonsID = @PersonsID and
				isnull(pdcc.DependentsID,0) = Case 	When (@DependentsID > 0) then @DependentsID 
									Else isnull(pdcc.DependentsID,0) 
								End and 
				pdcc.SendStatusFlag = 0 and
				pdcc.ProductsID = Case When (@ProductsID > 0) then @ProductsID Else pdcc.ProductsID End and 
				pdcc.RecordStatusFlag = 0
		End
	Else
		Begin
			Select 	@EmployersID = EmployersID,@eeClassID = eeClassID
			from Persons 
			Where PersonsID = @PersonsID

			Select 	@CobraFlag  = CobraFlag ,
				@ProofRequired = ProofRequired,
				@eeIRSEventID = eeIRSEventID
			from EmployersEvents 
			Where 	EmployersID = @EmployersID and  
				eeEventsID = @EventID

			If @CobraFlag = 1
				Begin
					If @ProcessFlag in (0,2)
						Begin
							Declare @intTotalRecords as int
							Declare @intCurrentRecord as int
							
							Create Table #CobraProducts
							(
								RecordID				int Identity (1,1) 	NOT NULL,
								ProductsID				int NULL,
								TerminateWaitingRuleID	int NULL
							)	
							--Declare Csr_CobraProducts Cursor FAST_FORWARD For
							
							Insert into #CobraProducts (ProductsID, TerminateWaitingRuleID)						
							Select p.ProductsID,ewr.TerminateWaitingRuleID
							from Products p
							INNER JOIN EmployersWaitingRule ewr ON p.ProductsID = ewr.ProductID
							Where 	p.COBRA_Flag = 1 and 
								p.EmployersID = @EmployersID and 
								ewr.eeEventID = @EventID and
								@eeClassID between ewr.RangeClassIDFrom and ewr.RangeClassIDTo and
								p.ProductsID = Case 	When (@ProductsID > 0) then @ProductsID
											Else p.ProductsID  End
							UNION
							Select p.ProductsID,ewr.TerminateWaitingRuleID
							from Products p
							LEFT OUTER JOIN EmployersWaitingRule ewr ON p.ProductsID = ewr.ProductID
							and ewr.eeEventID = @EventID and @eeClassID between ewr.RangeClassIDFrom and ewr.RangeClassIDTo
							Where 	p.COBRA_Flag = 1 and 
								p.EmployersID = @EmployersID and 
								p.ProductsID = @ProductsID AND
								@CoverageEndDate is NOT NULL

							--Open Csr_CobraProducts
							
							SELECT @intTotalRecords = Count(*)
							FROM	#CobraProducts

							Set	@intCurrentRecord = 0
							
							While (@intCurrentRecord < @intTotalRecords)
							--Fetch Next from Csr_CobraProducts into @ProductsID,@TerminationWaitingRuleID

							--While @@Fetch_Status = 0
								Begin
									Set @intCurrentRecord = @intCurrentRecord + 1
									
									Select 	@ProductsID = t.ProductsID,
											@TerminationWaitingRuleID = t.TerminateWaitingRuleID
									From	#CobraProducts t
									Where	t.[RecordID] = @intCurrentRecord
								
									Set @OptionsID = 0
									Set @CoverageLevelsID = 0
									Set @AppPersonRecordID = -1
									Set @PersonsCoverageID = 0
								
									If @CoverageEndDate is NULL
										Begin
											If @TerminationWaitingRuleID > 0
												exec stp_CalculateBeginandChangeDate @TerminationWaitingRuleID, @EventDate, @EffDate output
											Else
												If @EventID = 67 
													Set @EffDate = convert(varchar(10),getdate(),101)
												Else
													Set @EffDate = @EventDate
										End
									Else
										Set @EffDate = @CoverageEndDate

									--Select 'Eff Date', @EffDate,@ProductsID

									Select Top 1 	@OptionsID = Case	When (pc.PersonsCoverageID > 0) then pc.OptionsID 
														When (apc.PersonsCoverageID > 0) then apc.OptionsID 
														Else 0 
														End,
											@CoverageLevelsID = Case	When (pc.PersonsCoverageID > 0) then pc.eeCoverageLevelsID 
															When (apc.PersonsCoverageID > 0) then apc.eeCoverageLevelsID 
															Else 0 
															End,
											@AppPersonRecordID = Case	When (apc.AppPersonRecordID > 0) Then apc.AppPersonRecordID
															Else -1
															End ,
											@PersonsCoverageID = Case 	When (pc.PersonsCoverageID > 0) then pc.PersonsCoverageID
															When (apc.PersonsCoverageID > 0) then apc.PersonsCoverageID
															Else 0 
															End 
									from Persons p
										LEFT OUTER JOIN (PersonCoverage pc 
												inner join products pr on pc.productsid = pr.productsid and 
															pr.COBRA_Flag = 1 and
															pr.ProductsID = @ProductsID
												inner join options o on	pc.optionsid = o.optionsid and 
															o.optoutflag = 0
									)ON	pc.PersonsID = p.PersonsID AND 
										DateDiff(day ,pc.CoverageChangeDate , @EffDate ) >= 0 AND 
										DateDiff(day ,@EffDate , pc.CoverageEndDate ) >= 0  AND 
										DateDiff(day, pc.CoverageChangeDate, CoverageEndDate) <> 0 and
										pc.OptionsID = Case 	When (@ProcessFlag = 0) then pc.OptionsID
													Else @OptionsID 
												End and
										isnull(pc.eeCoverageLevelsID,0) = Case 	When (@ProcessFlag = 0) then isnull(pc.eeCoverageLevelsID,0)
															Else @CoverageLevelsID 
														End

										LEFT OUTER JOIN ((Select top 1 *  from AppPersonCoverage Where PersonsID = @PersonsID Order by SaveOrder Desc) apc 
												inner join products pr1 on 	apc.productsid = pr1.productsid and 
																pr1.COBRA_Flag = 1 and 
																pr1.ProductsID = @ProductsID
												inner join options o1 on 	apc.optionsid = o1.optionsid and 
																o1.optoutflag = 0
												)ON	apc.PersonsID = p.PersonsID AND 
													apc.eeApprovalFlagID = 1 AND 
													DateDiff(day,apc.CoverageChangeDate, @EffDate) >=  0 AND 
													DateDiff(day ,@EffDate , apc.CoverageEndDate ) >= 0 AND
													apc.CoverageChangeDate != apc.CoverageEndDate and
													apc.OptionsID = Case 	When (@ProcessFlag = 0) then apc.OptionsID
																Else @OptionsID 
															End and
													isnull(apc.eeCoverageLevelsID,0) = Case When (@ProcessFlag = 0) then isnull( apc.eeCoverageLevelsID,0)
																		Else @CoverageLevelsID 
																		End
									Where p.PersonsID = @PersonsID and (pc.PersonsCoverageID > 0 OR apc.PersonsCoverageID > 0 )
									Order By AppPersonRecordID desc
									--Select 'OptionsID = ', @OptionsID

									If @OptionsID > 0
										Begin
											Update PersonDependentCobraCoverage 
											set 	RecordStatusFlag = 1,
												AuditLogonID = @AuditLogonID 
											where 	SendStatusFlag = 0 and 
												ProductsID = @productsID and
												PersonsID = @PersonsID and 
												(DependentsID is null or DependentsID = 0) and
												RecordStatusFlag != 1

											Insert into PersonDependentCobraCoverage 
											(PersonsID, EmployersID,ProductsID,OptionsID, eeCoverageLevelsID, CoverageEndDate,
											eeEventsID, EventDate, SendStatusFlag, RecordStatusFlag, AuditLogonID,eeIRSEventID) 
											Values (@PersonsID, @EmployersID, @ProductsID,@OptionsID, @CoverageLevelsID, @EffDate, 
											@EventID, @EventDate, 0,0,@AuditLogonID,@eeIRSEventID)

											--Select 'AppPersonRecordID', @AppPersonRecordID
											if @AppPersonRecordID > 0 OR @PersonsCoverageID > 0
												Begin
													If @AppPersonRecordID > 0
														Begin
															-- AppPersonCoverage Working
															

															Update pdcc
																Set 	RecordStatusFlag = 1,
																	AuditLogonID = @AuditLogonID
															from PersonDependentCobraCoverage pdcc
																INNER JOIN AppDependentCoverage adc ON adc.DependentsID = pdcc.DependentsID
															Where 	adc.AppPersonRecordID = @AppPersonRecordID and
																adc.PersonsCoverageID = @PersonsCoverageID and
																(adc.CoverageEndDate is null or (adc.CoverageEndDate is NOT NULL and adc.eeEventID = @EventID)) and
																datediff(day, adc.CoverageChangeDate, adc.CoverageEndDate) <> 0 and
																pdcc.SendStatusFlag = 0 and 
																pdcc.ProductsID = @ProductsID and 
																pdcc.DependentsID = adc.DependentsID and
																pdcc.PersonsID = @PersonsID  and
																pdcc.RecordStatusFlag != 1


															Insert into PersonDependentCobraCoverage
															(PersonsID, EmployersID,DependentsID,ProductsID,OptionsID, eeCoverageLevelsID, CoverageEndDate,
															eeEventsID, EventDate, SendStatusFlag, RecordStatusFlag, AuditLogonID,eeIRSEventID) 
															Select @PersonsID,adc.EmployersID,adc.DependentsID,@ProductsID,@OptionsID,@CoverageLevelsID,@EffDate,
															@EventID,@EventDate,0,0,@AuditLogonID,@eeIRSEventID
															from AppDependentCoverage adc 
																INNER JOIN AppPersonCoverage apc ON apc.AppPersonRecordID = adc.AppPersonRecordID
															Where 	apc.PersonsID = @PersonsID and 
																adc.CoverageEndDate = @EffDate and
																adc.eeEventID = @EventID and 
																apc.AppPersonRecordID = @AppPersonRecordID
														End
													Else
														Begin
															-- Person Coverage Working
															Update pdcc
																Set 	RecordStatusFlag = 1,
																	AuditLogonID = @AuditLogonID
															from PersonDependentCobraCoverage pdcc
																INNER JOIN DependentCoverage adc ON adc.DependentsID = pdcc.DependentsID
															Where 	adc.PersonsCoverageID = @PersonsCoverageID and
																(adc.CoverageEndDate is null or (adc.CoverageEndDate is NOT NULL and adc.eeEventID = @EventID)) and
																datediff(day, adc.CoverageChangeDate, adc.CoverageEndDate) <> 0 and
																pdcc.SendStatusFlag = 0 and 
																pdcc.ProductsID = @ProductsID and 
																pdcc.DependentsID = adc.DependentsID and
																pdcc.PersonsID = @PersonsID  and
																pdcc.RecordStatusFlag != 1

															Insert into PersonDependentCobraCoverage
															(PersonsID, EmployersID,DependentsID,ProductsID,OptionsID, eeCoverageLevelsID, CoverageEndDate,
															eeEventsID, EventDate, SendStatusFlag, RecordStatusFlag, AuditLogonID,eeIRSEventID) 
															Select @PersonsID,dc.EmployersID,dc.DependentsID,@ProductsID,@OptionsID,@CoverageLevelsID,@EffDate,
															@EventID,@EventDate,0,0,@AuditLogonID,@eeIRSEventID
															from DependentCoverage dc 
																INNER JOIN PersonCoverage pc ON dc.personsCoverageID = pc.PersonsCoverageID
															Where 	pc.PersonsID = @PersonsID and 
																dc.CoverageEndDate = @EffDate and
																dc.eeEventID = @EventID and
																pc.PersonsCoverageID = @PersonsCoverageID

														End
												End
										End
							--		Fetch Next from Csr_CobraProducts into @ProductsID,@TerminationWaitingRuleID
								End -- While (@intCurrentRecord < @intTotalRecords)
								
								Drop Table #CobraProducts
							--	Close Csr_CobraProducts
							--	Deallocate Csr_CobraProducts
						End
					Else if @ProcessFlag in (1)
						Begin
							Select 	@ProdCobraFlag = COBRA_Flag, 
								@OptOutFlag = OptOutFlag
							From Products p 
								INNER JOIN Options o ON p.ProductsID = o.ProductsID and p.EmployersID = o.EmployersID
							Where 	p.ProductsID = @ProductsID and 
								o.OptionsID = @OptionsID

							If @ProdCobraFlag = 1 and @OptOutFlag = 0 -- Process only if the product supports cobra and the election is non optout
								Begin
									If @CoverageEndDate is NULL
										Begin
											Select	@TerminationWaitingRuleID = TerminateWaitingRuleID 
											from EmployersWaitingRule 
											Where	ProductID = @ProductsID and
												eeEventID = @EventID and 
												EmployersID = @EmployersID

											if @TerminationWaitingRuleID > 0
												exec stp_CalculateBeginandChangeDate @TerminationWaitingRuleID, @Eventdate, @EffDate output
											Else
												Set @EffDate = @Eventdate
											--			Select @EffDate
										End
									Else
										Set @EffDate = @CoverageEndDate


									-- For Dependent
									if @ProofRequired in (1,2)
									Set @RecordStatusFlag = 2
									else
									Set @RecordStatusFlag = 0

									Update PersonDependentCobraCoverage
									set 	RecordStatusFlag = 1,
										AuditLogonID = @AuditLogonID
									where 	SendStatusFlag = 0 and 
										ProductsID = @productsID and 
										PersonsID = @PersonsID and 
										DependentsID = @DependentsID and
										RecordStatusFlag != 1
										
									Insert into PersonDependentCobraCoverage 
									(PersonsID, DependentsID, EmployersID,ProductsID,OptionsID,eeCoverageLevelsID,
									CoverageEndDate, eeEventsID, EventDate, SendStatusFlag, RecordStatusFlag,AuditLogonID,eeIRSEventID) 
									Values 
									(@PersonsID, @DependentsID, @EmployersID, @ProductsID,@OptionsID, @CoverageLevelsID,
									@EffDate, @EventID, @EventDate, 0, @RecordStatusFlag, @AuditLogonID,@eeIRSEventID)

								End
						End
				End
		End
End			