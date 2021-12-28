
SET QUOTED_IDENTIFIER  OFF
SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE stage.Stp_P_NewBenefitsAssignment_ForPPP
@intPersonsID int,
@intEmployersID int,
@inteeEventID int,
@dtEventDate smalldatetime,
@intRehireFlag int,
@intAuditLogonID int,
@intPostCOBRAFlag int,
@intStatusEventID int,
@intEventPostFlag int output
AS

/********************************************************************************
FOR:		New Benefits Assignment Process For PPP
CAMPUS VERSION: 6.6
DATE CREATED:	6/1/2005
AUTHOR: 	Subhash
DESCRIPTION:	This procedure assigns newly eligible benefits for status and/or   
		eligiblity changes and opens an eligiblity event.

MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
________________________________________________________________________________
[Date]	   [Your Name]         [Description of Change]
 5/8/2006	Yogesh		Added logic to format the dates that are inserted to the eventtracker to remove
 				the time stamp. The time stamp causes campus website to fail  -- TD 5830
********************************************************************************/
--select 'Stp_P_NewBenefitsAssignment_ForPPP', @intPersonsID, @intEmployersID, @inteeEventID, @dtEventDate, @intRehireFlag, @intAuditLogonID 

Declare @tblEligibleBen table(ProductsID int, IsAutomatic int, PersonsCoverageID int, CoverageEndDate smalldatetime, 
		EventsID int, EventDate smalldatetime, eeClassID int, ProcessOrder int Identity(1,1))

Declare @intBenCount int, @intRecPosition int, @ToDay smalldatetime, @ProdID int, @IsAutoBenefit int, @GracePeriod int, @EvtTracMaxID int,
	@PostEventFlag int, @RecPos int, @PersonsCoverageID int, @intProductEligibleFlag int, @OptionCount int, @OptionsID int, @intOptionEligibleFlag int,
	@intIsOptnSalRngEligable int, @dtEffectiveDate smalldatetime, @dtCoverageEndDate smalldatetime, @intOptionDatesEligible int,
	@eeClassID int, @ClassEligibleFlag int, @IsEligible int, @PCEventsID int, @PCEventDate smalldatetime
Declare @eventsid int, @evtdate smalldatetime,@OptOutFlag tinyint, @EventPostEligible int
Declare @ClassChangeCount int, @RehireWithClassChangeFlag int, @clsEventDate smalldatetime, @EventProdCount int, @dtRehireEventDate smalldatetime,  @j int
Declare @TblEventProd Table(ProductsID int, IsAutoBenefit int, EventPostEligible int, IsEligible int, EventsID int, EventDate smalldatetime, ProcessOrder int identity(1,1))
Declare @cntCobraStatusRecord int
--Declare @DB_Inc varchar(20), @lSql nvarchar(200), @paramdef nvarchar(200), @FLogon int


Set @intRecPosition = 1
Set @RecPos = 1
Set @ToDay = convert(varchar(10),getdate(),101)
Set @PostEventFlag = 0
Set @evtdate = @dtEventDate
Set @j = 1
set @cntCobraStatusRecord = NULL

SET NOCOUNT ON

Select 	@ClassChangeCount = count(*)
From 	PersonProfileProcessing
Where	PersonsID = @intPersonsID
	And eeEventsID = 22
	And ProcessFlag = 0

If @intRehireFlag = 0 -- only eligibility changes
	begin
		Select @GracePeriod = GracePeriod from EmployersEvents where Employersid = @intEmployersID and eeEventsID = @inteeEventID
		if (datediff(day, @dtEventDate, @Today) <= @GracePeriod AND @GracePeriod != 0)
			Begin
				Select @EvtTracMaxID = isnull(max(EventTrackerID),0) +1 from EventTracker
			End
	end
Else if @intRehireFlag = 1 And @ClassChangeCount > 0 -- Term/retire to active & class change, user class change
	begin
		-- Assign the auto/non-auto (optout) benefits with class change event id if the class change event is posted
		-- If class change event is not posted, use New Hire event
		Set @RehireWithClassChangeFlag = 1
		Select @GracePeriod = GracePeriod from EmployersEvents where Employersid = @intEmployersID and eeEventsID = 22
		Select 	@clsEventDate = EventDate From 	PersonProfileProcessing Where PersonsID = @intPersonsID And eeEventsID = 22 And ProcessFlag = 0
		if (datediff(day, @clsEventDate, @Today) <= @GracePeriod AND @GracePeriod != 0)
			Begin
				Select @EvtTracMaxID = isnull(max(EventTrackerID),0) +1 from EventTracker
			End
	end

INSERT INTO @tblEligibleBen(ProductsID, IsAutomatic, PersonsCoverageID, CoverageEndDate, EventsID, EventDate, eeClassID)
SELECT	DISTINCT prod.ProductsID, prod.IsAutomatic, PCov.PersonsCoverageID, PCov.CoverageEndDate, 
		PCov.eeEventID, PCov.EventDate, P.eeClassID 
FROM 	Persons P  
	Inner Join Products prod ON P.EmployersID = prod.EmployersID 
	LEFT OUTER JOIN PersonCoverage PCov ON p.PersonsID = PCov.PersonsID
		AND prod.ProductsID = PCov.ProductsID 
	LEFT OUTER JOIN AppPersonCoverage apc ON p.PersonsID = apc.PersonsID
		AND prod.ProductsID = apc.ProductsID
WHERE 	P.PersonsID = @intPersonsID
	AND (PCov.PersonsCoverageID IS NULL OR PCov.CoverageEndDate IS NOT NULL)
	AND apc.PersonsCoverageID IS NULL
	AND ProductPlanStartDate < getdate()
	AND ProductPlanEndDate > getdate()
	AND (prod.ProductTerminationDate IS NULL OR prod.ProductTerminationDate > getdate())

Select @intBenCount = Count(*) from @tblEligibleBen
--select '@intBenCount', @intBenCount, '@intRecPosition', @intRecPosition
While @intRecPosition <= @intBenCount
	Begin
		Select 	@ProdID = ProductsID, @IsAutoBenefit = IsAutomatic, @PersonsCoverageID = PersonsCoverageID, 
			@dtCoverageEndDate = CoverageEndDate, @PCEventsID = EventsID, @PCEventDate = EventDate, @eeClassID = eeClassID 
		From 	@tblEligibleBen 
		Where 	ProcessOrder = @intRecPosition

		Set @intProductEligibleFlag = 0
		Set @ClassEligibleFlag = 0
		Set @IsEligible = 0
		Set @eventsid = @inteeEventID
		Set @EventPostEligible = 0
		Set @cntCobraStatusRecord = NULL
		
		-- Check Whether the event is configured or not if not then use SG&L
		If @intRehireFlag = 0
			Begin
				Set @eventsid = (Select TOP 1 eeEventID	
						From EmployersWaitingRule
						Where 	ProductID = @ProdID 
							and (eeEventID= @inteeEventID OR eeEventID  = 67) 
							and EffectiveWaitingRuleID > 0 
							and @eeClassID between RangeClassIDFrom and RangeClassIDTo
						Order by CASE  	WHEN eeEventID = 22 THEN 1
								WHEN eeEventID = 60 THEN 2
								WHEN eeEventID = 24 THEN 3
								WHEN eeEventID = 84 THEN 4
								WHEN eeEventID = 67 THEN 5
								END
						)

				If ISNULL(@eventsid,0) = 0
					Begin
						Set @eventsID = 67
						Set @evtdate = convert(varchar(10),getdate(),101)
					End
				Else
					Begin
						Set @evtdate = @dtEventDate
					End
			End
		Else if @RehireWithClassChangeFlag = 1 -- use class change or SG&L event
			Begin
				Set @eventsid = (Select TOP 1 eeEventID	
						From EmployersWaitingRule
						Where 	ProductID = @ProdID 
							and (eeEventID= 22 OR eeEventID  = 67) 
							and EffectiveWaitingRuleID > 0 
							and @eeClassID between RangeClassIDFrom and RangeClassIDTo
						Order by CASE  	WHEN eeEventID = 22 THEN 1
								WHEN eeEventID = 60 THEN 2
								WHEN eeEventID = 24 THEN 3
								WHEN eeEventID = 84 THEN 4
								WHEN eeEventID = 67 THEN 5
								END
						)

				If ISNULL(@eventsid,0) = 0
					Begin
						Set @eventsID = 67
						Set @evtdate = convert(varchar(10),getdate(),101)
					End
				Else
					Begin
						Set @evtdate = @clsEventDate
					End
			End

		EXEC stp_ProductEligible @intPersonsID, @intEmployersID, @ProdID, @eventsid, @evtdate, 2, @intProductEligibleFlag OUTPUT
		--select '@ProdID', @ProdID, '@intProductEligibleFlag',@intProductEligibleFlag, '*********************'
		If @intProductEligibleFlag = 1
			BEGIN
				If (Select count(*) from ClassesOptions Where ProductsID = @ProdID And eeClassID = @eeClassID) > 0 
					Set @ClassEligibleFlag = 1
				--select '@ClassEligibleFlag', @ClassEligibleFlag
				If @ClassEligibleFlag = 1
					Begin					
						Declare @tblEligibleOptions table(OptionsID int, OptionProcessOrder int Identity(1,1))
		
						If @intRehireFlag = 1
							begin
								INSERT INTO @tblEligibleOptions(OptionsID)
								SELECT	OptionsID  
								FROM 	Options
								WHERE	ProductsID = @ProdID
									And OptionsID NOT IN (Select OptionsID from PersonCoverage 
												Where PersonsID = @intPersonsID And ProductsID = @ProdID 
												And CoverageEndDate IS NOT NULL)
							end
						else
							begin
								INSERT INTO @tblEligibleOptions(OptionsID)
								SELECT	OptionsID  
								FROM 	Options
								WHERE	ProductsID = @ProdID

							end
								
						Select @OptionCount = Count(*) From @tblEligibleOptions 
		
						While @RecPos <= @OptionCount
							Begin
								Select @OptionsID = teo.OptionsID,@OptOutFlag = OptOutFlag 
								from @tblEligibleOptions teo
										INNER JOIN Options o ON teo.OptionsID= o.OptionsID
								Where teo.OptionProcessOrder = @RecPos

								Set @intOptionEligibleFlag = 0
								EXEC stp_CheckOptionEligible @OptionsID, @intPersonsID, @intEmployersID, 0, @intOptionEligibleFlag OUTPUT
								If @intOptionEligibleFlag = 1
									BEGIN
										Set @intIsOptnSalRngEligable = 0
										EXEC stp_CheckOptionSalaryRangeEligable @intEmployersID, @intPersonsID, @ProdID, @OptionsID, 1, @intIsOptnSalRngEligable OUTPUT
										If @intIsOptnSalRngEligable = 1
											BEGIN
												EXEC dbo.stp_GetEffectiveDate @intPersonsID, @intEmployersID, @ProdID, @eventsid, @evtdate, Null, @dtEffectiveDate OUTPUT, @OptionsID
				
												If @PersonsCoverageID IS NOT NULL
													If @dtCoverageEndDate >= @dtEffectiveDate
														BEGIN
															SET @dtEffectiveDate = convert(VARCHAR,DateAdd(day,1,@dtCoverageEndDate),101)
														END
				
												EXEC stp_CheckOptionStartTerminationRangeEligable @intEmployersID, @ProdID, @OptionsID, @dtEffectiveDate, 1, @intOptionDatesEligible OUTPUT
												--select '@intOptionDatesEligible', @intOptionDatesEligible												
												If @intOptionDatesEligible = 1 
													Begin
														If @OptOutFlag = 0
															begin
																Set @PostEventFlag = 1
																Set @EventPostEligible = 1 -- reset for each product
															end
															
														Set @IsEligible = 1
													End
											END
									END
								Set @RecPos = @RecPos + 1
							End
					End
			END
		--Select '@IsEligible', @IsEligible
		-- status change processed cobra record, then check the record is posted in cobra table, if not (because of configuration),
		-- then process cobra for eligility change
		If @intPostCOBRAFlag = 1
			Begin
				select @cntCobraStatusRecord = count(*) 
				from PersonDependentCobraCoverage PDCC
					Inner join PersonProfileProcessing PPP ON PPP.PersonsID = PDCC.PersonsID 
						And PPP.eeEventsID = PDCC.eeEventsID And PPP.EventDate = PDCC.EventDate
				where PPP.PersonsID = @intPersonsID
					and PPP.eeEventsID = @intStatusEventID
					and PPP.ProcessFlag = 0
					and PDCC.ProductsID = @ProdID
			End
		-- If person is not eligible for any other options or Status change did not posted a cobra record, then process cobra record for eligiblity change	
		-- (when the person is eligible for other options or status change already populated COBRA, do not populate COBRA Record)
		If (@intRehireFlag = 0 And @IsEligible = 0 And @dtCoverageEndDate IS NOT NULL And @intPostCOBRAFlag = 0) OR (@intPostCOBRAFlag = 1 And @cntCobraStatusRecord = 0)
			Begin
				Exec stp_ProcessCOBRAforPersonandDependent @intPersonsID,@PCEventsID,@PCEventDate,@intAuditLogonID,0,0,0,0,@ProdID,0,@dtCoverageEndDate 
			End

		If @RehireWithClassChangeFlag = 1 -- hold the values in the table for assignment of benefits based on the event posting condition
			begin
				Insert into @TblEventProd(ProductsID, IsAutoBenefit, EventPostEligible, IsEligible, EventsID, EventDate)
					Values (@ProdID, @IsAutoBenefit, @EventPostEligible, @IsEligible, @eventsid, @evtdate)
			end
		Else
			begin
				If ((@IsAutoBenefit = 1) OR (@IsAutoBenefit = 0 And (@EvtTracMaxID IS NULL OR @EventPostEligible = 0) And @intRehireFlag =0)) And @IsEligible = 1 -- assign defaults immediately
					Begin
					--SELECT '1.Stp_P_NewBenefitsAssignment_ForPPP', @intPersonsID , @ProdID, @eventsid, @evtdate, 3,@intAuditLogonID 
						
						Exec stp_P_DefaultAllocation 	@intPersonsID , 
										@ProdID, 
										@eventsid, 
										@evtdate, 
										3,
										@intAuditLogonID 
					End
			end


		Set @intRecPosition = @intRecPosition + 1
	End

Set @intEventPostFlag = @PostEventFlag
If ((@EvtTracMaxID IS NOT NULL) AND (@PostEventFlag = 1)) 
	Begin
		If @RehireWithClassChangeFlag = 1 -- assign auto/non-auto(optout) benefits based on the event(class change or SG&L) determined above
			begin
				Select @EventProdCount = Count(*) from @TblEventProd
				If @EventProdCount > 0
					Begin
						While @j <= @EventProdCount
							begin
								Select 	@ProdID = ProductsID, @IsAutoBenefit = IsAutoBenefit, @EventPostEligible = EventPostEligible,
									@IsEligible = IsEligible, @eventsid = EventsID, @evtdate = EventDate
								From 	@TblEventProd Where ProcessOrder = @j

								If ((@IsAutoBenefit = 1) OR (@IsAutoBenefit = 0 And @EventPostEligible = 0)) And @IsEligible = 1 -- assign defaults immediately
									Begin
										Exec stp_P_DefaultAllocation 	@intPersonsID , 
														@ProdID, 
														@eventsid, 
														@evtdate, 
														3,
														@intAuditLogonID 
									End
									
								set @j = @j + 1
							end
					End

				set @inteeEventID = 22 -- set the values so that class change event is posted
				set @dtEventDate = @clsEventDate
				
			end

		IF Not Exists(Select * from EventTracker where PersonsID = @intPersonsID And eeEventsID = @inteeEventID And StatusFlag > 0 And Datediff(day,EventDate, @dtEventDate) = 0)
			Begin
				Insert Into EventTracker (EventTrackerID,PersonsID, EmployersID, eeEventsID, EventDate, EventCloseDate, StatusFlag,DateOpened,AuditLogonID)
					Values(@EvtTracMaxID, @intPersonsID, @intEmployersID, @inteeEventID, convert(varchar(10),@dtEventDate,101), Convert(varchar(10),DateAdd(day, @GracePeriod, @dtEventDate),101),2,@Today,@intAuditLogonID)
			End
		Else
			Begin
				Set @intEventPostFlag = 0
			End
	End
Else
	Begin
		If @RehireWithClassChangeFlag = 1 -- event is not being posted, so assign auto/non-auto(optout) benefits based on NH event
			begin
				Select @EventProdCount = Count(*) from @TblEventProd
				If @EventProdCount > 0
					Begin
						Select @dtRehireEventDate  = EventDate
						from PersonProfileProcessing
						Where 	PersonsID = @intPersonsID 
							and EmployersID = @intEmployersID 
							and ProcessFlag = 0 
							and eeEventsID = 40

						While @j <= @EventProdCount
							begin
								Select 	@ProdID = ProductsID, @IsAutoBenefit = IsAutoBenefit, @EventPostEligible = EventPostEligible,
									@IsEligible = IsEligible, @eventsid = EventsID, @evtdate = EventDate
								From 	@TblEventProd Where ProcessOrder = @j
	
								If ((@IsAutoBenefit = 1) OR (@IsAutoBenefit = 0 And @EventPostEligible = 0)) And @IsEligible = 1 -- assign defaults immediately
									Begin
										Exec stp_P_DefaultAllocation 	@intPersonsID , 
														@ProdID, 
														1, 
														@dtRehireEventDate, 
														3,
														@intAuditLogonID 
									End
									
								set @j = @j + 1
							end
					End
				
			end

		If @intRehireFlag = 0 -- not a rehire & not eligible to post an event, set the output flag to '0'
			Begin
				Set @intEventPostFlag = 0
			End
	End

GO
