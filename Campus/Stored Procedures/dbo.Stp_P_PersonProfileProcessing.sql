if exists (select * from sysobjects where id = object_id(N'[dbo].[Stp_P_PersonProfileProcessing]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Stp_P_PersonProfileProcessing]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE dbo.Stp_P_PersonProfileProcessing
@intPersonsID int,
@intEmployersID int
AS

/********************************************************************************
FOR:		SchedulePersonProfileUpdateProcessing
CAMPUS VERSION: 4.5
DATE CREATED:	[Date]
AUTHOR: 	[Author Name]

MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
________________________________________________________________________________
06/07/02	Subhash		Procedure Encrypted
06/15/2004	yogesh			changed the delete procedures to handle the coverageid's correctly
07/20/2004	yogesh			added "personslevelcoverage" to the delete list
08/13/2004	cknight			TD #1331 send new-hire email to rehires
03/21/2004	yogesh			td#3556, When going from Retirement/Retirement with Pay status to Active, 
							Campus should not delete the personcoverage records that do not have a 
							end date on it.
5/20/2005	Subhash		changes included for PPP & SGL in Release 6.6
6/16/2005	yogesh		changed the email processing logic to include the persons table in the 
						join, the newvalue code was giving problems for changes other than
						person status. TD 4212/Release 6.6
6/29/2006	R. Collins	Removed the Persons table from several joins where deadlocks with
						mapper demo loads was occurring.
						Added DEADLOCK_PRIORITY LOW 
						TD 6033/Release 7.33729
10/31/2007	Carlis		Delete records from NextYearDefaultAllocationProcessed
********************************************************************************/

SET NOCOUNT ON
SET	DEADLOCK_PRIORITY LOW

/* Start Test Code--
Declare @intPersonsID int,
@intEmployersID int,
@inteeEventsID int,
@vOldValue varchar(50),
@vNewValue varchar(50),
@dtEventDate smalldatetime,
@intAuditLogonID int,
@intRecordID int

Select 
@intPersonsID = 1023,
@intEmployersID = 1,
@inteeEventsID = 40,
@vOldValue = 1,
@vNewValue = 14,
@dtEventDate = '5/25/2005',
@intAuditLogonID = 3,
@intRecordID = 17005
*/ -- End Test Code --

Declare @Old_EventID int, @LastterminationDate smalldatetime, @ReInstatementMaxDays int, @HireDate smalldatetime, @logonID int
Declare @EmailRequestID int, @Today smalldatetime

Declare @intBenCount int, @intRecPosition int, @ProdID int 
Declare @intEvtID int, @dtEvtDate smalldatetime
Declare @DB_Inc varchar(20), @lSql nvarchar(200), @paramdef nvarchar(200), @FLogon int

Declare @tblAutoBen Table(ProductsID int, ProcessOrder int Identity(1,1))
Set @intRecPosition = 1

Declare @RehireFlag tinyint,@PostCobra tinyint,@inteeEventsID int,
		@vOldValue varchar(50),@vNewValue varchar(50),@dtEventDate smalldatetime,
		@intAuditLogonID int,@intRecordID int,@EligibilityChange tinyint,
		@ClassCount int,@LocationCount int,@AddressCount int,@SalaryCount int,
		@eeEventsID int,@EventDate smalldatetime,@GracePeriod int,@PostEvent tinyint,
		@EligibilityStatus tinyint, @StatusEventID int
Declare @userPasswordID int, @DisableLogonFlag int,@NHGracePeriod int,@NotReinstatementMaxDays int
Declare @CreditsProcessFlag tinyint

set @Today = convert(varchar,getdate(),101)
Set @RehireFlag = 0
Set @PostCobra = 0
Set @StatusEventID = 0

BEGIN
	--Delete records from NextYearDefaultAllocationProcessed
	DELETE FROM NextYearDefaultAllocationProcessed WHERE PersonsID = @intPersonsID

	-- PERSONSTATUS LOGIC PROCESSING START
	Select @inteeEventsID = eeEventsID,@vOldValue = OldValue,
			@vNewValue  = NewValue,@dtEventDate  = EventDate,
			@intAuditLogonID  = AuditLogonID,@intRecordID  = RecordID
	from PersonProfileProcessing
	Where 	PersonsID = @intPersonsID and
			EmployersID = @intEmployersID and
			ProcessFlag = 0 and
			((eeEventsID > 35 and eeEventsID < 54) or  (eeEventsID in (62,63,64)))

	If @inteeEventsID > 0
		Begin
			-- Do Status Change Processing
			Set @vOldValue = cast(@vOldValue as int)
			Set @vNewValue = cast(@vNewValue as int)
			If @vOldValue = @vNewValue
				Begin
					if @vNewValue in (1,5,13,15,16)
						Begin
						--Reterminate Coverage with new Event Date
							exec dbo.stp_ReTerminatePersonnew @intPersonsID , @intAuditLogonID  , @inteeEventsID , @dtEventDate
							Set @PostCobra = 1
						--Select '1'
						End
					Else if @vNewValue in (2)
						Begin
						--Reterminate Coverage with new Event Date
							exec dbo.stp_ReTerminatePersonnew @intPersonsID , @intAuditLogonID  , @inteeEventsID , @dtEventDate
							Set @PostCobra = 1
						--Select '1A'
						End
					Else if @vNewValue in (3,9)
						Begin
						--Reterminate Coverage with new Event Date
						--Select 'dbo.stp_ReTerminatePersonnew @intPersonsID , @intAuditLogonID  , @inteeEventsID , @dtEventDate' 
						--return
							exec dbo.stp_ReTerminatePersonnew @intPersonsID , @intAuditLogonID  , @inteeEventsID , @dtEventDate
							Set @PostCobra = 1
						--Select '1B'
						End
					Else if @vNewValue in (4,10,18,19,20)
						Begin
						--Reterminate Coverage with new Event Date
							exec dbo.stp_ReTerminatePersonnew @intPersonsID , @intAuditLogonID  , @inteeEventsID , @dtEventDate
							Set @PostCobra = 1
						--Select '1C'
						End
					Else if @vNewValue in (17)
						Begin
						--Reterminate Coverage with new Event Date
							exec dbo.stp_ReTerminatePersonnew @intPersonsID , @intAuditLogonID  , @inteeEventsID , @dtEventDate
							Set @PostCobra = 1
						--Select '1D'
						End
				End
			Else
				Begin
					Select @Old_EventID = e.eeEventsID from eeEvents e , eePersonStatus s where 
						s.eePersonStatusID = @vOldValue and e.EventName = 'Status to ' + s.Description 

					If @vNewValue = 14 AND @vOldValue in (1,5,13,15,16,3,9,6) -- New Status is to Active: apply rehire logic
						Begin 
							Select @ReInstatementMaxDays = ReInstateMentMaxDays,@NotReinstatementMaxDays = NotReInstatementMaxDays from Employers where EmployersID = @intEmployersID
							Select @LastTerminationDate = LastTerminationDate, @HireDate = HireDate from Persons where PersonsID = @intPersonsID
							--Select @ReInstatementMaxDays, @LastTerminationDate, @HireDate
							If ((@LastTerminationdate is null) or (datediff(day, @LastTerminationDate, @HireDate) <= @ReInstatementMaxDays )) and @vOldValue not in (3,9)
								Begin
									--select @intPersonsID, @Old_EventID , @inteeEventsID , @dtEventDate , @intAuditLogonID 
									exec dbo.Stp_ReActivateCoverage @intPersonsID, @Old_EventID , @inteeEventsID , @dtEventDate , @intAuditLogonID 
									--Select '3A'
								End
							Else-- Delete Term'd benefits
								
								Begin
									Delete bcp from BeneficiaryCoveragePercents bcp 
										INNER JOIN Dependents d ON bcp.DependentsID = d.DependentsID
										LEFT OUTER JOIN PersonCoverage pc ON pc.PersonsID = bcp.PersonsID and pc.ProductsID = bcp.ProductsID and pc.CoverageEndDate is NOT NULL
										LEFT OUTER JOIN AppPersonCoverage apc ON apc.PersonsID = bcp.PersonsID and apc.ProductsID = bcp.ProductsID and pc.CoverageEndDate is NOT NULL
										LEFT OUTER JOIN PendingPersCoverage ppc ON ppc.PersonsID = bcp.PersonsID and ppc.ProductsID = bcp.ProductsID and pc.CoverageEndDate is NOT NULL
									Where 	(pc.PersonsID is NOT NULL OR apc.PersonsID is NOT NULL OR ppc.PersonsID is NOT NULL) and
											bcp.PersonsID = @intPersonsID
	
									Delete bcp from NextYearBenCvgPer bcp  
										INNER JOIN Dependents d ON bcp.DependentsID = d.DependentsID
										LEFT OUTER JOIN NextYearPersonCoverage nypc ON nypc.PersonsID = bcp.PersonsID and nypc.ProductsID = bcp.ProductsID and nypc.CoverageEndDate is NOT NULL
										LEFT OUTER JOIN NextYearPendingPersCoverage nyppc ON nyppc.PersonsID = bcp.PersonsID and nyppc.ProductsID = bcp.ProductsID and nyppc.CoverageEndDate is NOT NULL
									Where 	(nypc.PersonsID is NOT NULL OR nyppc.PersonsID is NOT NULL) and
											bcp.PersonsID = @intPersonsID
	
									Delete From NextYearDependentCoverage where PersonsCoverageID in (Select Distinct
										PersonsCoverageID from NextYearPersonCoverage Where PersonsID = @intPersonsID and CoverageEndDate is NOT NULL)
									Delete From DependentCoverage where PersonsCoverageID in (Select Distinct 
										PersonsCoverageID from PersonCoverage Where PersonsID = @intPersonsID and CoverageEndDate is NOT NULL)
									Delete From AppDependentCoverage where PersonsCoverageID in (Select Distinct
										PersonsCoverageID from AppPersonCoverage Where PersonsID = @intPersonsID and CoverageEndDate is NOT NULL)
	
									Delete from NextYearPendingPersLevelCoverage Where PersonsCoverageID in ( Select Distinct
									 PersonsCoverageID from NextYearPendingPersCoverage Where personsID = @intPersonsID and CoverageEndDate is NOT NULL)
									Delete from NextYearPersonsLevelCoverage Where PersonsCoverageID in (Select Distinct
									 PersonsCoverageID from NextYearPersonCoverage WHere PersonsID = @intPersonsID and CoverageEndDate is NOT NULL)
									Delete from PendingPersLevelCoverage Where PersonsCoverageID  in (Select Distinct
									 PersonsCoverageID from PendingPersCoverage WHere personsID = @intPersonsID and CoverageEndDate is NOT NULL)
									Delete from AppPersonsLevelCoverage Where PersonsCoverageID in (Select Distinct 
									 PersonsCoverageID from AppPersonCoverage WHere PersonsID = @intPersonsID and CoverageEndDate is NOT NULL)
									Delete from EventPersonsLevelCoverage Where PersonsCoverageID in (Select Distinct 
									 PersonsCoverageID from EventPersonCoverage Where PersonsID = @intPersonsID and CoverageEndDate is NOT NULL)
									Delete from PersonsLevelCoverage Where PersonsCoverageID in (Select Distinct 
									 PersonsCoverageID from PersonCoverage Where PersonsID = @intPersonsID and CoverageEndDate is NOT NULL)
	
									Delete from NextYearPendingPersCoverage where PersonsID = @intPersonsID and CoverageEndDate is NOT NULL
									Delete from NextYearPersonCoverage where PersonsID = @intPersonsID and CoverageEndDate is NOT NULL
									Delete from PendingPersCoverage where PersonsID = @intPersonsID and CoverageEndDate is NOT NULL
									Delete from AppPersonCoverage where PersonsID = @intPersonsID and CoverageEndDate is NOT NULL
									Delete from EventPersonCoverage Where PersonsiD = @intPersonsID and CoverageEndDate is NOT NULL
									Delete from PersonCoverage where PersonsID = @intPersonsID and CoverageEndDate is NOT NULL
									
									-- Select Grace Period for New Hire
									Select @NHGracePeriod = isnull(GracePeriod,0) from EmployersEvents 
										Where 	EmployersID = @intEmployersID and eeEventsID =1	

									Set @RehireFlag = 1

									-- COBRA PROCESSING
									If exists (Select * from PersonDependentCobraCoverage 
											Where 	PersonsID = @intPersonsID and SendStatusFlag = 0 and RecordStatusFlag = 0)
										Exec STP_ProcessCOBRAForPersonAndDependent @intPersonsID, 0,@Today, @intAuditLogonID, 0,0,0, 0, 0,2
							
								End
							-- Reset UserName & Password
							if exists(Select * from Employers Where EmployersID = @intEmployersID And CensusLoadUserFlag = 0 And SignOnType = 0)
								Begin
									select @userPasswordID = userPasswordID from employerUserPassword where employersID=@intEmployersID and userPasswordFlag=0
									select @DisableLogonFlag = DisableLogonFlag from EmployerPersonStatus Where Employersid = @intEmployersID And eePersonStatusID = @vOldValue
									
									If (@userPasswordID !=4 OR @userPasswordID IS NULL) AND @DisableLogonFlag = 0 -- Old status disbled the logon, so reset. (if logon access still enabled do not reset)
										exec dbo.Stp_CreateUserNamePasswordForPersons @intPersonsID
								End
						End
					Else
						Begin
							if @vOldValue in (1,5,13,15,16) -- Old value is termination related status
								Begin
								If @vNewValue in (1,5,13,15,16,2,3,9)
									Begin
										--Select '2'
										--return
										-- Terminate all active coverage if New Status Event termination Flag = 1
										Exec dbo.stp_TerminatePersonnew @intPersonsID , @intAuditLogonID , @inteeEventsID , @dtEventDate 
										Set @PostCobra = 1
									End
								End
							Else if @vOldValue = 2 -- Old value is death Status
								Begin
								If @vNewValue = 14
									Begin
									-- Select '4'
									-- Reactivate all terminated coverage due to death status
									exec dbo.Stp_ReActivateCoverage @intPersonsID, @Old_EventID , @inteeEventsID , @dtEventDate , @intAuditLogonID 
										
									End
								End
							Else if @vOldValue in (3,9) -- Old value is Retirement related Status
								Begin
								If @vNewValue in (2,3,9)
									Begin
									--Select '5'
										Exec dbo.stp_TerminatePersonnew @intPersonsID , @intAuditLogonID , @inteeEventsID , @dtEventDate 
										Set @PostCobra = 1
									-- Terminate all active coverage if New Status Event termination Flag = 1
									End
								End
							Else if @vOldValue in (4,10,18,19,20) -- Old value is Leave of absence
								Begin
								If @vNewValue in (1,5,13,15,16,2,3,9,17,4,10,18,19,20)
									Begin
									-- Terminate all active coverage if New Status Event termination Flag = 1
										Exec dbo.stp_TerminatePersonnew @intPersonsID , @intAuditLogonID , @inteeEventsID , @dtEventDate 
										Set @PostCobra = 1
									--Select '7'
									End
								Else if @vNewValue = 14
									Begin
									--Reactivate all terminated coverage due to Leave of Absence related status
										exec dbo.Stp_ReActivateCoverage @intPersonsID, @Old_EventID , @inteeEventsID , @dtEventDate , @intAuditLogonID 
									--Select '8'
									End
								End
							Else if @vOldValue = 14 -- Old Value is Active
								Begin
								If @vNewValue in (1,5,13,15,16,2,3,9,17,4,10,18,19,20)
									Begin
									-- Terminate all active coverage if New Status Event termination Flag = 1
										Exec dbo.stp_TerminatePersonnew @intPersonsID , @intAuditLogonID , @inteeEventsID , @dtEventDate 
										Set @PostCobra = 1
									--Select '9'
									End
								End		
							Else if @vOldValue = 17 -- Old value is Long term Disability
								Begin
								If @vNewValue in (1,5,13,15,16,2,3,9,4,10,18,19,20)
									Begin
										Exec dbo.stp_TerminatePersonnew @intPersonsID , @intAuditLogonID , @inteeEventsID , @dtEventDate 
										Set @PostCobra = 1
									-- Terminate all active coverage if New Status Event termination Flag = 1
									--Select '10'
									End
								Else if @vNewValue = 14
									Begin
									-- Reactivate all terminated coverage due to long term disability status
									exec dbo.Stp_ReActivateCoverage @intPersonsID, @Old_EventID , @inteeEventsID , @dtEventDate , @intAuditLogonID 
									--Select '11'
									End
								End
							Else if @vOldValue = 6 -- Old Value is Terminated - COBRA
								Begin
								If @vNewValue = 2
									Begin
									-- Terminate all active coverage if New Status Event termination Flag = 1
										Exec dbo.stp_TerminatePersonnew @intPersonsID , @intAuditLogonID , @inteeEventsID , @dtEventDate 
										Set @PostCobra = 1
									--Select '11'
									End
								End
							/* -- Not permitted
							Else If @vOldValue = 7 -- Old Value is Active - COBRA
								Begin
								If @vNewValue in (2,3,9)
									Begin
									-- Terminate all active coverage if New Status Event termination Flag = 1
									Exec dbo.stp_TerminatePersonnew @intPersonsID , @intAuditLogonID , @inteeEventsID , @dtEventDate 
									--Select '13'
									End
								End
							*/
						End
				End

			-- POST COBRA ONLY FOR ELIGIBLE STATUS RELATED CHANGES
			If @PostCobra = 1 
			Begin
				--if "Status to EVENT" supports COBRA, then do the COBRA processing.
				Select @PostCobra = CobraFlag 
				From EmployersEvents
				Where eeEventsID = @inteeEventsID
					And EmployersID = @intEmployersID
			End


			If @PostCobra = 1
			Begin
				Exec stp_ProcessCOBRAforPersonandDependent @intPersonsID,@inteeEventsID,@dtEventDate,@intAuditLogonID,0
				Set @StatusEventID = @inteeEventsID
			End
		End
	-- PERSONSTATUS PROCESSING END
	
	-- ELIGIBILITY DATA CHANGE PROCESSING START
	--select 'Stp_P_PersonProfileProcessing:', '@EligibilityChange', @EligibilityChange
	-- Decide Event to Use
	Select @EligibilityChange  = count(*) 
	from 	PersonProfileProcessing 
	Where	PersonsID = @intPersonsID and 
			eeEventsID in (22,60,24,84)	and 
			ProcessFlag = 0

	Select @ClassCount = count(*)
	
	-- figure out eligibilities configured
	
	Select @ClassCount = count(*)
	from ClassesOptions clo
		INNER JOIN PersonProfileProcessing ppp ON ppp.EmployersID = clo.EmployersID
	Where 	ppp.PersonsID = @intPersonsID and
			ppp.eeEventsID = 22 and
			ppp.ProcessFlag = 0 and	
			clo.eeClassID in (ppp.OldValue,ppp.NewValue)

	Select @LocationCount  = count(*)
	from EmployersLocationOptions elo
			INNER JOIN PersonProfileProcessing ppp ON ppp.EmployersID = elo.EmployersID
			INNER JOIN Options o ON ppp.EmployersID = o.EmployersID
	Where 	ppp.PersonsID = @intPersonsID and
			ppp.eeEventsID = 60 and
			ppp.ProcessFlag = 0 and
			elo.EmployersLocationID in (ppp.OldValue,ppp.NewValue) and
			o.LocationZipEligibilityType > 0

	Select @AddressCount = count(*)
		from Options o
			INNER JOIN PersonProfileProcessing ppp ON ppp.EmployersID = o.EmployersID
		Where 	ppp.PersonsID = @intPersonsID and
				ppp.eeEventsID = 24 and
				ppp.ProcessFlag = 0 and
			(o.HomeZipEligibiltyType > 0 OR o.WorkZipEligibilityType > 0)

	Select @SalaryCount  = count(*)
	from Products pr
		INNER JOIN Options o ON o.ProductsID = pr.ProductsID
		INNER JOIN PersonProfileProcessing ppp ON ppp.EmployersID = pr.EmployersID
	Where	ppp.PersonsID = @intPersonsID and
				ppp.eeEventsID = 84 and
				ppp.ProcessFlag = 0 and
			((pr.SalaryEligibilityFlag > 0) OR (o.SalaryEligibilityFlag > 0))
	
	If @EligibilityChange > 1 -- Multuple Eligibilities Changed
		Begin
			
			If @ClassCount > 0
				Begin
					Set @eeEventsID = 22
					Select @EventDate = EventDate, @intAuditLogonID = AuditLogonID from PersonProfileProcessing 
						Where 	PersonsID = @intPersonsID and 
								eeEventsID = 22 and
								ProcessFlag  =0
				End
			
			If @LocationCount > 0
				Begin
					If @eeEventsID in (22)
						Begin
							Set @eeEventsID = 67
						End
					Else
						Begin
							Set @eeEventsID = 60
							Select @EventDate = EventDate, @intAuditLogonID = AuditLogonID from PersonProfileProcessing 
								Where 	PersonsID = @intPersonsID and 
										eeEventsID = 60 and
										ProcessFlag  =0
						End
				End
			
			If @AddressCount > 0
				Begin
					If @eeEventsID in (22,60,67)
						Begin
							Set @eeEventsID = 67
						End
					Else
						Begin
							Set @eeEventsID = 24
							Select @EventDate = EventDate, @intAuditLogonID = AuditLogonID from PersonProfileProcessing 
								Where 	PersonsID = @intPersonsID and 
										eeEventsID = 24 and
										ProcessFlag  =0
						End
				End
			
			If @SalaryCount > 0
				Begin
					If @eeEventsID in (22,60,24,67)
						Begin
							Set @eeEventsID = 67
						End
					Else
						Begin
							Set @eeEventsID = 84
							Select @EventDate = EventDate, @intAuditLogonID = AuditLogonID from PersonProfileProcessing 
								Where 	PersonsID = @intPersonsID and 
										eeEventsID = 84 and
										ProcessFlag  =0
						End
				End

		End
	Else If @EligibilityChange = 1
		Begin
			Select 	@eeEventsID = eeEventsID, @vOldValue = OldValue,
					@vNewValue  = NewValue, @EventDate = EventDate,
					@intAuditLogonID  = AuditLogonID, @intRecordID  = RecordID
			from PersonProfileProcessing
			Where 	PersonsID = @intPersonsID and
					EmployersID = @intEmployersID and
					ProcessFlag = 0 and
					(eeEventsID in (22,24,60,84))
					and case when eeEventsID = 22 then @ClassCount
							When eeEventsID = 24 then @AddressCount
							When eeEventsID = 60 then @LocationCount
							When eeEventsID = 84 then @SalaryCount End > 0
		End
	
	-- Terminate Benefits Begin
	-- Eligibility Changed and there is a valid event to be used for termination.
	--select 'Stp_P_PersonProfileProcessing:', '@EligibilityChange', @EligibilityChange, '@eeEventsID', @eeEventsID, '@EventDate', @EventDate
	if @EligibilityChange > 0 and @eeEventsID > 0
		Exec stp_P_EligibilityChange	@intPersonsID,
						@intEmployersID,
						@eeEventsID,
						@EventDate,
						@intAuditLogonID
										
	-- Terminate Benefits End

	
	-- Activate Benefits Begin	
	If @RehireFlag = 1 OR @EligibilityChange > 0	
		Begin
			If @RehireFlag = 1
				begin
					Set @intEvtID = 1
					Set @dtEvtDate = @dtEventDate
				end
			else
				begin
					Set @intEvtID = @eeEventsID
					Set @dtEvtDate = @EventDate
				end
			If @intEvtID > 0
				-- SELECT '@intEvtID', @intEvtID, '@dtEvtDate', @dtEvtDate	
				Exec Stp_P_NewBenefitsAssignment_ForPPP @intPersonsID, @intEmployersID, @intEvtID, @dtEvtDate,
							@RehireFlag, @intAuditLogonID, @PostCobra, @StatusEventID, @PostEvent output
		End	
	
	--Activate Benefits End
	-- ELIGIBILITY DATA CHANGE PROCESSING END
	
	-- SEND EMAIL
	Select @DB_Inc = IncCampusDatabaseName from eeDatabaseName
	Set @lSql = 'Select @FLogon = L.FirstLogon 
			From ' + ltrim(@DB_Inc) + '.dbo.Logon L
			Inner Join Persons P ON P.LogonID = L.LogonID
			Where P.PersonsID = ' + cast(@intPersonsID as varchar)
	
	Set @lSql = N''+ltrim(@lSql)+''
	Set @paramdef = N' @Flogon int Output'
	Exec sp_executesql @lSql, @paramdef, @FLogon Output

	If @RehireFlag = 1
		Begin
			--- Send New Hire Email depending on condition
			Select @GracePeriod = GracePeriod 
			from EmployersEvents 
			Where	eeEventsID =  1 and
					EmployersID = @intEmployersID
			
			If @GracePeriod > 0
				Begin
					If @PostEvent = 1
						Begin
							If dateadd(dd,@GracePeriod,@HireDate) > getdate()
								Begin
									IF Exists 	(SELECT * FROM Persons p
																INNER JOIN EmployerPersonStatus eps ON p.EmployersID = eps.EmployersID and
																										p.eePersonStatusID = eps.eePersonStatusID
																INNER JOIN EmailTemplates et ON eps.EmployersID = et.EmployersID
													WHERE 	p.PersonsID = @intPersonsID and
															eps.EmployersID=@intEmployersID AND 
															ReceiveEmailFlag = 1 and
															et.eeEmailTypesID = 1
												)
										Exec stp_email_insert_request 1,@intPersonsID,NULL,NULL,NULL,NULL,NULL,@intAuditLogonID,@EmailRequestID output
								End
							Else 
								Begin
									IF Exists 	(SELECT * FROM Persons p
																INNER JOIN EmployerPersonStatus eps ON p.EmployersID = eps.EmployersID and
																										p.eePersonStatusID = eps.eePersonStatusID
																INNER JOIN EmailTemplates et ON eps.EmployersID = et.EmployersID
													WHERE 	p.PersonsID = @intPersonsID and
															eps.EmployersID=@intEmployersID AND 
															ReceiveEmailFlag = 1 and
															et.eeEmailTypesID = 10
												)
										Exec stp_email_insert_request 10,@intPersonsID,NULL,NULL,NULL,NULL,NULL,@intAuditLogonID,@EmailRequestID output
								End
						End
					Else
						Begin
							IF Exists 	(SELECT * FROM Persons p
														INNER JOIN EmployerPersonStatus eps ON p.EmployersID = eps.EmployersID and
																								p.eePersonStatusID = eps.eePersonStatusID
														INNER JOIN EmailTemplates et ON eps.EmployersID = et.EmployersID
											WHERE 	p.PersonsID = @intPersonsID and
													eps.EmployersID=@intEmployersID AND 
													ReceiveEmailFlag = 1 and
													et.eeEmailTypesID = 17
										)
								Exec stp_email_insert_request 17,@intPersonsID,NULL,NULL,NULL,NULL,NULL,@intAuditLogonID,@EmailRequestID output
						End
					
				End
		End
	Else
		Begin
			If @PostEvent = 1 AND @FLogon in (0,1)
				Begin
					IF Exists 	(SELECT * FROM Persons p
												INNER JOIN EmployerPersonStatus eps ON p.EmployersID = eps.EmployersID and
																						p.eePersonStatusID = eps.eePersonStatusID
												INNER JOIN EmailTemplates et ON eps.EmployersID = et.EmployersID
									WHERE 	p.PersonsID = @intPersonsID and
											eps.EmployersID=@intEmployersID AND 
											ReceiveEmailFlag = 1 and
											et.eeEmailTypesID = 2
								)
						Exec stp_email_insert_request 2,@intPersonsID,NULL,NULL,NULL,NULL,NULL,@intAuditLogonID,@EmailRequestID output
				End
		End
	
	Update PersonProfileProcessing 
		set ProcessFlag = 1 
	where 	PersonsID = @intPersonsID and
			ProcessFlag = 0
			
END
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
