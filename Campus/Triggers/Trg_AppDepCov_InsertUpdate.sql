if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[trg_AppDepCov_InsertUpdate]') and OBJECTPROPERTY(id, N'IsTrigger') = 1)
drop trigger [dbo].[trg_AppDepCov_InsertUpdate]
GO

SET QUOTED_IDENTIFIER ON
GO
SET ANSI_NULLS ON 
GO
--OK for Campus 4.0 - PK
CREATE TRIGGER dbo.trg_AppDepCov_InsertUpdate ON dbo.AppDependentCoverage 
FOR INSERT, UPDATE

AS
/*-----------------------------------------------------------------------------------------------------------------------------------------
FOR:		AppDependentCoverage Record  Insert, Update
CAMPUS VERSION: 
DATE CREATED:	
AUTHOR: 	
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
4/18/2005	yogesh			added field list to the insert statement
4/21/2005	yogesh			udpated the trigger for 6.6 related logic and indented code
2/27/2008	BViall			Added Trigger Bypass code (TD #8439)
3/27/2008	Subhash			DC update query modified to avoid mismatched Dependents for the coverage - TD#8547
___________________________________________________________________________________________________________________

--------------------------------------------------------------------------------------------------------------------------------------------*/
IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
BEGIN

declare 	@CBD smalldatetime,@CCD smalldatetime,@CED smalldatetime,@SynchFlag tinyint,
        	@AppFlag int,@ADRID integer,@PCID integer,@eeEventID integer,@DCID integer,
        	@EventDate smalldatetime,@AuditLogonID int,@eeElectionTypeID int,@APPPCID int ,
        	@RejectedAppID int, @MaxRejectedID int,@PersonsID int, @ProductsID int, @DependentsID int

Declare	@OptID_ADC int,@CovID_ADC int,@OptID_DC int,@CovID_DC int, @CarID_Old int,@CarID_New int,
	@Termdate smalldatetime

--Select 'DepIns'

If Update(eeApprovalFlagID) or update(CoverageEndDate)
	Begin
		declare cInserted cursor FAST_FORWARD for 
			select 	adc.CoverageBeginDate, adc.CoverageChangeDate, adc.eeApprovalFlagID,
					adc.AppDepRecordID, adc.PersonsCoverageID, adc.eeEventID, adc.DependentCoveragesID,
					adc.CoverageEndDate, adc.eeElectionTypeID, adc.EventDate, adc.AuditLogonID, adc.AppPersonRecordID,
					adc.OptionsID,adc.eeCoverageLevelsID, adc.DependentsID
			from 	 AppDependentCoverage adc 
						INNER JOIN Inserted I on adc.AppDepRecordID = I.AppDepRecordID
		open cInserted

		fetch next from cInserted into 	@CBD, @CCD,  @AppFlag, @ADRID, @PCID, @eeEventID, @DCID, @CED, @eeElectionTypeID, 
            								@EventDate, @AuditLogonID, @APPPCID,@OptID_ADC,@CovID_ADC,@DependentsID
		while @@fetch_status = 0
			begin
				-- COBRA Processing
				if (@APPPCID > 0) 
					begin 
						If Exists( Select * from AppPersonCoverage where AppPersonRecordID = @APPPCID) -- ttweb #4585
							Select @PersonsID = PersonsID, @ProductsID = ProductsID 
							from AppPersonCoverage 
							where AppPersonRecordID = @APPPCID
						Else
							Select @PersonsID = personsID, @ProductsID = ProductsID 
							from PersonCoverage 
							where PersonsCoverageID  = @PCID
					end
				else
					Select @PersonsID = personsID, @ProductsID = ProductsID from PersonCoverage where PersonsCoverageID  = @PCID

				-- select '2.', '@PersonsID', @PersonsID, '@ProductsID', @ProductsID,  ' @CBD', @CBD, ' @CCD', @CCD, ' @AppFlag',  @AppFlag, ' @ADRID', @ADRID, ' @PCID',  @PCID,  ' @eeEventID', @eeEventID, ' @DCID', @DCID, ' @CED', @CED, ' @eeElectionTypeID', @eeElectionTypeID, ' @EventDate', @EventDate, ' @AuditLogonID', @AuditLogonID, ' @APPPCID',@APPPCID
				-- Changes for ttweb 5013, yogesh , 9/24/2003
				-- Combined two update statements into one and based it on a case statement, yogesh
				If @AppFlag in (1,4)
					Begin
						If @CED is NULL
							Begin
								Update pdcc
									Set RecordStatusFlag = 1,
										AuditLogonID = @AuditLogonID
								from PersonDependentCobraCoverage pdcc
									INNER JOIN AppDependentCoverage adc ON 	pdcc.DependentsID = adc.DependentsID and
														pdcc.EmployersID = adc.EmployersID
								Where 	adc.AppDepRecordID = @ADRID and
									pdcc.PersonsID = @PersonsID and
									pdcc.ProductsID = @ProductsID and
									pdcc.SendStatusFlag = 0 and
									pdcc.RecordStatusFlag in (2,0) and
									@AppFlag = 1
							End
						Else
							Begin
								Update pdcc
									Set RecordStatusFlag = Case 	When adc.eeApprovalFlagID = 1 then 0 
																When adc.eeApprovalFlagID = 4 then 1 
																Else RecordStatusFlag End
								from PersonDependentCobraCoverage pdcc
									INNER JOIN AppDependentCoverage adc ON 	pdcc.DependentsID = adc.DependentsID and
														pdcc.eeEventsID = adc.eeEventID and
														pdcc.EmployersID = adc.EmployersID and
														pdcc.EventDate = adc.EventDate
								Where 	adc.AppDepRecordID = @ADRID and
									pdcc.PersonsID = @PersonsID and
									pdcc.ProductsID = @ProductsID and
									pdcc.RecordStatusFlag = 2 and
									pdcc.SendStatusFlag = 0							
							End
					End		

				--COBRA Processing End

				-- if @CED is not null and @CED < @CCD, set @CED = @CCD 
				-- this logic has been moved to instead of triggers so this condition will never be satisfied here,
				-- but kept here for "just in case!!"
				if (@CED is not null) and (@CED < @CCD) 
					begin
						update 	AppDependentCoverage 
						set 	CoverageEndDate = @CCD
						where 	AppDepRecordID = @ADRID
					end

				-- QC# 9948: Dep Cov was Termed earlier by an event such as EE Term or Life Event, 
				-- then adjust the term date on the prior termed coverages those are pending/future approved.
				if (@CED is not null and Exists(select * from AppDependentCoverage 
													where AppDepRecordID != @ADRID 
														and DependentCoveragesID = @DCID and CoverageEndDate > @CED))
					begin
						update AppDependentCoverage
						set CoverageEndDate = @CED,
							AuditLogonID = @AuditLogonID
						where AppDepRecordID != @ADRID 
								and DependentCoveragesID = @DCID 
								and CoverageEndDate > @CED 
					end
				-- check that all criteria is met:
				-- cov begin date & cov change date <= today
				-- not synched yet

		        -- approved
				if ( (@CBD <= getdate()) and (@CCD <= getdate()) and (@AppFlag = 1))
					begin
						-- move the record only when there exists an pc coverage record (for new hires). 
						-- there could be an existing record for old hires, but the app pc coverage record moves as part of the transaction
						if Exists (select * from PersonCoverage where PersonsCoverageID = @PCID)
							AND Not Exists (select * from AppPersonCoverage where AppPersonRecordID = @APPPCID)
							begin
								-- if its already there, update, otherwise insert
								if (exists (select * from DependentCoverage where DependentCoveragesID = @DCID and DependentsID = @DependentsID ) )
									begin
										If @CED is NULL
											Begin
												Select @OptID_DC = OptionsID, @CovID_DC = eeCoverageLevelsID from DependentCoverage where DependentCoveragesID = @DCID

												If @OptID_DC <> @OptID_ADC
													Begin
														Select @CarID_Old = CarriersID from Options Where OptionsID = @OptID_DC
														Select @CarID_New = CarriersID from Options Where OptionsID = @OptID_ADC
														Set  @Termdate = dateadd(dd,-1,@CCD)
														if @CarID_Old <> @CarID_New 
															Begin
																Update DependentCoverage 
																	Set	CarrierTerminationDate = Case 	When (@Termdate < CoverageChangeDate) Then CoverageChangeDate 
																										Else @Termdate End,
																		ProdOptCovTerminationDate = Case 	When (@Termdate < CoverageChangeDate) Then CoverageChangeDate 
																											Else @Termdate End,
																		CoverageEndDate = Case 	When (@Termdate < CoverageChangeDate) Then CoverageChangeDate 
																									Else @Termdate End
																Where DependentCoveragesID = @DCID
															End
														Else
															Begin
																Update DependentCoverage 
																	Set	ProdOptCovTerminationDate = Case 	When (@Termdate < CoverageChangeDate) Then CoverageChangeDate 
																											Else @Termdate End,
																		CoverageEndDate = Case 	When (@Termdate < CoverageChangeDate) Then CoverageChangeDate 
																									Else @Termdate End
																Where DependentCoveragesID = @DCID
															End
													End
															Else
																Begin
																	if (@CovID_ADC is not Null and @CovID_ADC > 0) and (@CovID_DC is not null and @CovID_DC > 0 ) 
																		Begin
																			if @CovID_ADC <> @CovID_DC
																				Begin
																					Update DependentCoverage 
																						Set	ProdOptCovTerminationDate = Case 	When (@Termdate < CoverageChangeDate) Then CoverageChangeDate 
																																Else @Termdate End
																					where PersonsCoverageID = @PCID
																				End
																		End
																End
											End

										--TD#8547
										update 	DependentCoverage
										set 	ProductStartDate = adc.ProductStartdate,
											CoverageBeginDate = adc.CoverageBeginDate,
											CoverageChangeDate = adc.CoverageChangeDate,
											CoverageEndDate = adc.CoverageEndDate,
											TerminationAssignmentDate = adc.TerminationAssignmentDate,
											eeElectionTypeID = adc.eeElectionTypeID,
											eeEventID = adc.eeEventID,
											EventDate = adc.EventDate,
											PCPName1 = adc.PCPName1,
											PCPName2 = adc.PCPName2,
											EstPcP1Patient = adc.EstPcP1Patient,
											EstPcP2Patient = adc.EstPcP2Patient,
											AssignmentDate = adc.AssignmentDate,
											EmployerKey = adc.EmployerKey,
											AuditLogonID = adc.AuditLogonID,
											ProductsID = adc.ProductsID,
											OptionsID = adc.OptionsID,
											eeCoverageLevelsID = adc.eeCoverageLevelsID,
											CarrierStartDate = adc.CarrierStartDate,
											CarrierTerminationDate = adc.CarrierTerminationDate,
											ProdOptCovTerminationDate = adc.ProdOptCovTerminationDate
											from 	AppDependentCoverage adc
											where 	DependentCoverage.DependentCoveragesID = adc.DependentCoveragesID
													and adc.AppDepRecordID = @ADRID
													and DependentCoverage.DependentsID = adc.DependentsID
													and DependentCoverage.PersonsCoverageID = adc.PersonsCoverageID
									end
								else
									begin
										insert into DependentCoverage (DependentCoveragesID, DependentsID, PersonsCoverageID, EmployersID, 
										ProductStartDate, CoverageBeginDate, CoverageChangeDate, CoverageEndDate, TerminationAssignmentDate,
										eeElectionTypeID, eeEventID, PCPName1, PCPName2, EstPcp1Patient, EstPcp2Patient, AssignmentDate,  EmployerKey, 
										EventDate, AuditLogonID,ProductsID,OptionsID,eeCoverageLevelsID,CarrierStartDate,CarrierTerminationDate,ProdOptCovTerminationDate)
										select 	DependentCoveragesID, DependentsID, PersonsCoverageID, EmployersID, 
										ProductStartDate, CoverageBeginDate, CoverageChangeDate, CoverageEndDate, TerminationAssignmentDate, eeElectionTypeID, 
										eeEventID, PCPName1, PCPName2, EstPcp1Patient, EstPcp2Patient, AssignmentDate, EmployerKey,  
										EventDate, AuditLogonID,ProductsID,OptionsID,eeCoverageLevelsID,CarrierStartDate,CarrierTerminationDate,ProdOptCovTerminationDate
										from 	AppDependentCoverage 
										where 	AppDepRecordID = @ADRID
									end   -- end choose to insert or update DepCoverage

								delete AppDependentCoverage where AppDepRecordID = @ADRID
							end -- end if, pc exists for this dependent coverage
               				end    --- end if , passed all criteria
				else if (@CCD > getDate()) and (@AppFlag = 1)  -- Parent record of AppPersonCoverage is synchronized in PersonCoverage but App Dependent Coverage
								-- has effective date in future and still residing in appDependentCoverage..			
					Begin
						if not (exists(select * from AppPersonCoverage where AppPersonRecordID = @APPPCID))
							Begin
								Update AppDependentCoverage 
								set AppPersonrecordID = 0
								where AppDepRecordID = @ADRID
							End
					End		

				if (@AppFlag = 4)
					begin
						--Select @MaxRejectedID = isnull(max(RejectedID),0) + 1 from RejectedAppDependentCoverage
						Exec stp_S_NewID 12,1,0,0,0,0,0,@AuditLogonID,@MaxRejectedID output
						If @APPPCID = 0
							begin
								insert into RejectedAppDependentCoverage
								(AppDepRecordID, DependentCoveragesID, DependentsID, PersonsCoverageID, EmployersID, ProductStartDate, CoverageBeginDate, 
								CoverageChangeDate,  CoverageEndDate, TerminationAssignmentDate, PseudoSSN, eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, 
								EstPCP1Patient, EstPCP2Patient, AssignmentDate, OverageCoverageFlag, EmployerKey, eeApprovalFlagID, ApprovedBy, ApprovalDate, 
								RejectionReason, ProofDocument, ProofSubmissionDate, SaveOrder, PriorCoverageMonth, ReasonID, ReasonText, 
								AppPersonRecordID, DataChangeDate, AuditLogonID,RejectedAppID,RejectedID,ProductsID,OptionsID,
								eeCoverageLevelsID,CarrierStartDate,CarrierTerminationDate,ProdOptCovTerminationDate)
								select AppDepRecordID, DependentCoveragesID, DependentsID, PersonsCoverageID, EmployersID, ProductStartDate, CoverageBeginDate, 
								CoverageChangeDate,  CoverageEndDate, TerminationAssignmentDate, PseudoSSN, eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, 
								EstPCP1Patient, EstPCP2Patient, AssignmentDate, OverageCoverageFlag, EmployerKey, eeApprovalFlagID, ApprovedBy, ApprovalDate, 
								RejectionReason, ProofDocument, ProofSubmissionDate, SaveOrder, PriorCoverageMonth, ReasonID, ReasonText, 
								AppPersonRecordID, DataChangeDate, AuditLogonID, 0, @MaxRejectedID,ProductsID,OptionsID,eeCoverageLevelsID,CarrierStartDate,
								CarrierTerminationDate,ProdOptCovTerminationDate from AppDependentCoverage where AppDeprecordID = @ADRID
							End
						Else
							begin
								Select @RejectedAppID = RejectedAppID from RejectedAppPersonCoverage where AppPersonRecordID = @APPPCID
								If @RejectedAppID is not Null
									begin
									--Select @MaxRejectedID = isnull(max(RejectedID),0) + 1 from RejectedAppDependentCoverage
										insert into RejectedAppDependentCoverage 
										(AppDepRecordID, DependentCoveragesID, DependentsID, PersonsCoverageID, EmployersID, ProductStartDate, CoverageBeginDate, 
										CoverageChangeDate,  CoverageEndDate, TerminationAssignmentDate, PseudoSSN, eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, 
										EstPCP1Patient, EstPCP2Patient, AssignmentDate, OverageCoverageFlag, EmployerKey, eeApprovalFlagID, ApprovedBy, ApprovalDate, 
										RejectionReason, ProofDocument, ProofSubmissionDate, SaveOrder, PriorCoverageMonth, ReasonID, ReasonText, 
										AppPersonRecordID, DataChangeDate, AuditLogonID,RejectedAppID,RejectedID,ProductsID,OptionsID,eeCoverageLevelsID,CarrierStartDate,
										CarrierTerminationDate,ProdOptCovTerminationDate)
										select AppDepRecordID, DependentCoveragesID, DependentsID, PersonsCoverageID, EmployersID, ProductStartDate, CoverageBeginDate, 
										CoverageChangeDate,  CoverageEndDate, TerminationAssignmentDate, PseudoSSN, eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, 
										EstPCP1Patient, EstPCP2Patient, AssignmentDate, OverageCoverageFlag, EmployerKey, eeApprovalFlagID, ApprovedBy, ApprovalDate, 
										RejectionReason, ProofDocument, ProofSubmissionDate, SaveOrder, PriorCoverageMonth, ReasonID, ReasonText, 
										AppPersonRecordID, DataChangeDate, AuditLogonID,@RejectedAppID, @MaxRejectedID,ProductsID,OptionsID,eeCoverageLevelsID,CarrierStartDate,
										CarrierTerminationDate,ProdOptCovTerminationDate from AppDependentCoverage where AppDeprecordID = @ADRID
									end
								Else
									begin
										insert into RejectedAppDependentCoverage 
										(AppDepRecordID, DependentCoveragesID, DependentsID, PersonsCoverageID, EmployersID, ProductStartDate, CoverageBeginDate, 
										CoverageChangeDate,  CoverageEndDate, TerminationAssignmentDate, PseudoSSN, eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, 
										EstPCP1Patient, EstPCP2Patient, AssignmentDate, OverageCoverageFlag, EmployerKey, eeApprovalFlagID, ApprovedBy, ApprovalDate, 
										RejectionReason, ProofDocument, ProofSubmissionDate, SaveOrder, PriorCoverageMonth, ReasonID, ReasonText, 
										AppPersonRecordID, DataChangeDate, AuditLogonID,RejectedAppID,RejectedID,ProductsID,OptionsID,eeCoverageLevelsID,CarrierStartDate,
										CarrierTerminationDate,ProdOptCovTerminationDate)
										select AppDepRecordID, DependentCoveragesID, DependentsID, PersonsCoverageID, EmployersID, ProductStartDate, CoverageBeginDate, 
										CoverageChangeDate,  CoverageEndDate, TerminationAssignmentDate, PseudoSSN, eeElectionTypeID, eeEventID, EventDate, PCPName1, PCPName2, 
										EstPCP1Patient, EstPCP2Patient, AssignmentDate, OverageCoverageFlag, EmployerKey, eeApprovalFlagID, ApprovedBy, ApprovalDate, 
										RejectionReason, ProofDocument, ProofSubmissionDate, SaveOrder, PriorCoverageMonth, ReasonID, ReasonText, 
										AppPersonRecordID, DataChangeDate, AuditLogonID,0, @MaxRejectedID,ProductsID,OptionsID,eeCoverageLevelsID,CarrierStartDate,CarrierTerminationDate,
										ProdOptCovTerminationDate from AppDependentCoverage where AppDeprecordID = @ADRID
									end
							end
         		           		delete AppDependentCoverage where AppDepRecordID = @ADRID
                			end

				fetch next from cInserted into 	@CBD, @CCD, @AppFlag, @ADRID, @PCID, @eeEventID, @DCID, @CED, @eeElectionTypeID, 
            										@EventDate,  @AuditLogonID, @APPPCID,@OptID_ADC,@CovID_ADC, @DependentsID
			end    -- cursor loop
	close cInserted
	deallocate cInserted
End

END



