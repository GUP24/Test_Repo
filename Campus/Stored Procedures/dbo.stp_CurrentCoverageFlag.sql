
if exists (select * from sysobjects where id = object_id(N'[dbo].[stp_CurrentCoverageFlag]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[stp_CurrentCoverageFlag]
GO

SET QUOTED_IDENTIFIER  OFF
SET ANSI_NULLS  ON 
GO
/********************************************************************************
FOR:		CurrentCoverageFlag
CAMPUS VERSION: 2.1
DATE CREATED:	01/01/2000
AUTHOR: 	Pradeep Kumar
DESCRIPTION	Will indicate that person has made all his current year election 
		for eligible products to go for Annual enrollment process.
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________
06/05/02	sdarisipudi	Procedure Encrypted
08/30/2004	yogesh		added code to handle the new flag values for "CurrentBenefitFlag"
9/30/2004	yogesh		added "Convert" function on the getdate() function to handle datetime issues
10/1/2004	yogesh		if there is one option for the product and the ee is not eligible in CY allow ee to enter into ny. (159)
11/17/2004	yogesh		fixed TD 2175 item, that required AE to check for CY data based on eventtracker and admin site
8/18/2005	yogesh		added fix for State and Location Eligibility Check before proceeding ahead with the election check
						This fix is part of release 6.6/ TD 3826
6/7/2007	subhash		Exclude unadministrated products for the check. TD# 6460
********************************************************************************/

CREATE PRocedure dbo.stp_CurrentCoverageFlag
(
@PersonID int, @EmployersID int, @ReturnFlag int OUTPUT
)

as

--Select @PersonID = 217467,@EmployersID = 139

declare @ProductsID int
declare @SetFlag tinyint 
declare @blnProdElg int
declare @dtDate SmallDateTime
declare @EvtID int
declare @EvtDate smalldatetime
Declare @i int, @j int
Declare @HomeState int, @WorkState int, @OverrideState int, @OverrideEligibilityFlag tinyint

Select @ReturnFlag = 0 
Select @dtDate = getdate()
Declare @AEScheduleTable Table(ProductsID int,ProcessOrder int identity(1,1))

SET NOCOUNT ON

select @ReturnFlag = Case When (CurrentBenefitFlag  in (0,2)) then 0
							When (CurrentBenefitFlag = 1) then 1
							End
					from Employers where EmployersID = @EmployersID
if @ReturnFlag = 0 
      begin
		Insert into @AEScheduleTable (ProductsID)
			Select Distinct oesp.ProductsID 
				from OESchedules oes 	
					INNER JOIN OEScheduleProducts oesp ON oes.OESchedulesID = oesp.OESchedulesID 
					INNER JOIN Persons p ON oes.eeClassID = p.eeClassID and oes.EmployersLocationID = oes.EmployersLocationID
					INNER Join NextYearProducts pr ON oesp.ProductsID = pr.ProductsID
				Where 	oes.BeginDate <= getdate() and 
						oes.EndDate >= convert(varchar(10),getdate(),101) and p.PersonsID = @PersonID and oes.EmployersID = @EmployersID 
					and pr.eeProductTypeID != 9
	      
	      if (Select count(*) from @AEScheduleTable) <= 0
	      	Begin
			If exists (Select *
					from OESchedules oes 	
						INNER JOIN OEScheduleProducts oesp ON oes.OESchedulesID = oesp.OESchedulesID 
						INNER JOIN Persons p ON oes.eeClassID = p.eeClassID and oes.EmployersLocationID = oes.EmployersLocationID
						INNER Join NextYearProducts pr ON oesp.ProductsID = pr.ProductsID
					Where 	p.PersonsID = @PersonID and oes.EmployersID = @EmployersID and pr.eeProductTypeID != 9) OR
					(Select count(*) from EventTracker Where PersonsID = @PersonID and eeEventsID = 2 and StatusFlag = 1 and EventCloseDate > getdate()) > 0

				Insert into @AEScheduleTable (ProductsID)
				Select Distinct oesp.ProductsID 
					from OESchedules oes 	
						INNER JOIN OEScheduleProducts oesp ON oes.OESchedulesID = oesp.OESchedulesID 
						INNER JOIN Persons p ON oes.eeClassID = p.eeClassID and oes.EmployersLocationID = oes.EmployersLocationID
						INNER Join NextYearProducts pr ON oesp.ProductsID = pr.ProductsID
					Where 	p.PersonsID = @PersonID and oes.EmployersID = @EmployersID and pr.eeProductTypeID != 9
	      	End

	      Select count(*) from @AEScheduleTable

	      if (Select count(*) from @AEScheduleTable) <= 0
	      	Set @ReturnFlag = 0
	      Else
	      	BEGIN
	      		Select @i = count(*) from @AEScheduleTable
	      		Set @j  =1

				Select 	@HomeState = ees.eeStatesID,
						@OverrideState = ees1.eeStatesID,
						@OverrideEligibilityFlag = p.OverrideEligibilityFlag
				from Persons p 
						INNER JOIN eeStates ees ON p.State = ees.State
						LEFT OUTER JOIN eeStates ees1 ON p.OverrideState = ees1.State
				Where p.PersonsID = @PersonID
	
				Select @WorkState = ees.eeStatesID from
					Persons p 
						INNER JOIN EmployersLocation el ON p.EmployersLocationID = el.EmployersLocationID 
						INNER JOIN eeStates ees ON el.State = ees.State
				Where p.PersonsID = @PersonID

	      		While @j <= @i
				BEGIN
	      				Select @ProductsID = ProductsID from @AEScheduleTable Where ProcessOrder = @j
	      				
	      				Exec dbo.stp_ProductEligible @PersonID, @EmployersID, @ProductsID, 2, @dtDate , 1, @blnProdElg output 

					if @blnProdElg = 1
						Set @SetFlag = 1
					Else
						Set @SetFlag = 0
					--Select @ProductsID,@SetFlag
					if @SetFlag  =1 
						Begin
							exec stp_GetEventIDAndDate @PersonID , @ProductsID , @EvtID OUTPUT, @EvtDate OUTPUT 
							Exec dbo.stp_ProductEligible @PersonID, @EmployersID, @ProductsID, @EvtID, @EvtDate, 2, @blnProdElg output 

							If @blnProdElg = 1
								Begin
									If Exists (Select * from ClassesOptions clo
												INNER JOIN Persons p ON clo.EmployersID = p.EmployersID and clo.eeClassID = p.eeClassID 
												INNER JOIN Options o ON clo.OptionsID = o.OptionsID
												where p.PersonsID = @PersonID and clo.ProductsID = @ProductsID and o.OptOutFlag = 0
												)	
										Set @SetFlag = 1
									Else 
										Set @SetFlag = 0
			
									If @SetFlag = 1
										Begin
											If Exists (Select * from Options Where LocationZipEligibilityType = 1 and 
															ProductsID = @ProductsID and OptOutFlag = 0 and OptionTerminationDate is NULL and 
															GrandFatherOptionFlag = 0)
												Begin
													if Not Exists (Select * from Options o 
																		INNER JOIN EmployersLocationOptions elo ON o.OptionsID = elo.OptionsID
																		INNER JOIN Persons p ON p.EmployersLocationID = elo.EmployersLocationID
																	Where p.PersonsID = @PersonID and o.ProductsID = @ProductsID and o.OptOutFlag = 0 
																	and o.OptionTerminationDate is NULL and o.GrandFatherOptionFlag = 0)
														Set @SetFlag = 0
												End
										End

									If @SetFlag = 1
										Begin
											If Exists (Select * from Options Where HomeZipEligibiltyType = 2 and 
															ProductsID = @ProductsID and OptOutFlag = 0 and OptionTerminationDate is NULL and 
															GrandFatherOptionFlag = 0)
												Begin
													If Not Exists (Select * from Options o 
																		INNER JOIN EmployersStateOptions eso ON o.OptionsID = eso.OptionsID
																	Where o.ProductsID = @ProductsID and eso.HomeWorkFlag = 0 AND 
																			o.HomeZipEligibiltyType = 2 and o.OptOutFlag = 0 AND 
																			o.OptionTerminationDate is NULL and o.GrandFatherOptionFlag = 0 and
																			(	(eso.eeStatesID = @HomeState) OR 
																				(eso.eeStatesID = @OverrideState and @OverrideEligibilityFlag = 1)
																			)
																)
														Set @SetFlag = 0
												End
										End


									If @SetFlag = 1
										Begin
											If Exists (Select * from Options Where WorkZipEligibilityType = 2 and 
															ProductsID = @ProductsID and OptOutFlag = 0 and OptionTerminationDate is NULL and 
															GrandFatherOptionFlag = 0)
												Begin
													If Not Exists (Select * from Options o 
																		INNER JOIN EmployersStateOptions eso ON o.OptionsID = eso.OptionsID
																	Where o.ProductsID = @ProductsID and eso.HomeWorkFlag = 1 AND 
																			o.WorkZipEligibilityType = 2 and o.OptOutFlag = 0 AND 
																			o.OptionTerminationDate is NULL and o.GrandFatherOptionFlag = 0 and
																			(	(eso.eeStatesID = @WorkState) OR 
																				(eso.eeStatesID = @OverrideState and @OverrideEligibilityFlag = 1)
																			)
																)
														Set @SetFlag = 0
												End
										End
								End
							Else
								Set @SetFlag = 0
						End
					Else
						Set @SetFlag = 0
					--Select 'After Check', @ProductsID,@SetFlag
					if @SetFlag = 1
						begin
    							if exists (select  *  from PersonCoverage where ProductsID = @ProductsID 
      											and EmployersID = @EmployersID and personsID = @PersonID)
									Begin
										--Select 'PersonCoverage', @ProductsID
			       						set @ReturnFlag = 1
									End
			     				else 
      								begin
       									if exists (select  *  from AppPersonCoverage where eeApprovalFlagID = 1 and 
												ProductsID = @ProductsID and EmployersID = @EmployersID and PersonsID = @PersonID)
											Begin
												--Select 'AppPersonCoverage', @ProductsID
					       						set  @ReturnFlag = 1
											End
				       					else
				       						begin
				         						set @ReturnFlag = 0 
				         						break
				         					end
        							end       
      					end
					else  /* if setflag is 0 Return flag must be 1 */
						set @ReturnFlag = 1

      				Set @j = @j + 1
				END
	      	END
	end
--Select @ReturnFlag


GO
SET QUOTED_IDENTIFIER  OFF
SET ANSI_NULLS  ON 
GO

