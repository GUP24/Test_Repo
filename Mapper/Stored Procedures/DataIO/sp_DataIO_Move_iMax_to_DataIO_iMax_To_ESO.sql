Create Procedure stage.sp_DataIO_Move_iMax_to_DataIO_iMax_To_ESO (  
  @intClientID int,  
  @intJobID int,  
  @intSystemID int,  
  @intDirectionFlag int)  
  
As Begin  
  
 /*************************************************************************  
 Purpose : Moves data From iMaxxxx tables to the DataIOiMaxxxx tables  
 Inputs :  
 Returns :  
 Created : 27-Apr-2015  
 History : Richard W. Collins 27-Apr-2015 QC# 201803  
  
 **************************************************************************  
 Declare @intClientID int = 30012  
 Declare @intJobID int = 3910  
 Declare @intSystemID int = 1  
 Declare @intDirectionFlag int = 1  
  
 Exec sp_DataIO_Move_iMax_to_DataIO_iMax_To_eEnroll2_ESO @intClientID, @intJobID, @intSystemID, @intDirectionFlag  
 *************************************************************************/  
 Declare @varMessage varchar(255)  
 Declare @varLogMsg varchar(255)  
 Declare @vcRegValue varchar(255)  
 Declare @varSPName varchar(50) = 'sp_DataIO_Move_iMax_to_DataIO_iMax_To_ESO'  
 Declare @intJobRunLogID int  
 Declare @intX01JobId int  
  
 Begin Try  
  
  /******************************************************************  
  Get JobRunLogID  
  *******************************************************************/  
  Set @varLogMsg = 'Get JobRunLogID'  
  
  Exec sp_mapGetDBRegValue @intClientID,  
         @intJobID,  
         'CurrentJobRunLogID',  
         @vcRegValue Output  
  
  Set @intJobRunLogID = @vcRegValue  
  
  Set @varLogMsg = @varLogMsg + ' - ' + Cast (@intJobRunLogID As VarChar)  
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
  
  /******************************************************************  
  Get iMax Load Job ID  
  *******************************************************************/  
  Set @varLogMsg = 'Get iMax Load ID (X01)'  
  
  Exec sp_mapGetDBRegValue @intClientID,  
         @intJobID,  
         'X01JobId',  
         @vcRegValue Output  
  
  Set @intX01JobId = @vcRegValue  
  
  Set @varLogMsg = @varLogMsg + ' - ' + Cast (@intX01JobId As VarChar)  
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
  
  /******************************************************************  
  Populate DataIOiMaxFileMetaData  
  *******************************************************************/  
  Set @varLogMsg = 'Populate DataIOiMaxFileMetaData'  
  
  Insert Into DataIOiMaxFileMetaData (  
   mapJobID,  
   mapJobRunLogID,  
   mapDirectionFlag,  
   mapSystemID,  
   mapClientID,  
   mapRecordType,  
   mapActionCode,  
   mapErrorCode,  
   FileName,  
   FileType,  
   FileVersion,  
   FileID,  
   FileSeqNumber,  
   SponsorCount,  
   ContractCount,  
   SenderID,  
   SentDate,  
   SentTime,  
   ReceiverID,  
   ReceivedDate,  
   ReceivedTime,  
   BatchControlNumber,  
   SponsorCarrierID,  
   MaintenanceType,  
   UsageInd)  
  Select  
   @intJobID,   -- mapJobID  
   @intJobRunLogID, -- mapJobRunLogID  
   @intDirectionFlag, -- mapDirectionFlag  
   @intSystemID,  -- mapSystemID  
   @intClientID,  -- mapClientID  
   Null,    -- mapRecordType  
   Null,    -- mapActionCode  
   Null,    -- mapErrorCode  
   FileName,  
   FileType,  
   FileVersion,  
   FileID,  
   FileSeqNumber,  
   SponsorCount,  
   ContractCount,  
   SenderID,  
   SentDate,  
   SentTime,  
   ReceiverID,  
   ReceivedDate,  
   ReceivedTime,  
   BatchControlNumber,  
   SponsorCarrierID,  
   MaintenanceType,  
   UsageInd  
  From iMaxFileMetaData  
  Where mapJobID = @intX01JobID  
  
  Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)  
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
  
  /******************************************************************  
  Populate DataIOiMaxSponsor  
  *******************************************************************/  
  Set @varLogMsg = 'Populate DataIOiMaxSponsor'  
  
  Insert Into DataIOiMaxSponsor (  
   mapJobID,  
   mapJobRunLogID,  
   mapDirectionFlag,  
   mapSystemID,  
   mapClientID,  
   mapRecordType,  
   mapActionCode,  
   mapErrorCode,  
   SenderId,  
   SponsorId,  
   PrimaryStreet,  
   SecondaryStreet,  
   City,  
   County,  
   State,  
   PostalCode,  
   CountryCode,  
   Name,  
   TaxID,  
   GroupIdentifier,  
   MarketSegment)  
  Select  
   @intJobID,    -- mapJobID  
   @intJobRunLogID,  -- mapJobRunLogID  
   @intDirectionFlag,  -- mapDirectionFlag  
   @intSystemID,   -- mapSystemID  
   @intClientID,   -- mapClientID  
   Null,     -- mapRecordType  
   Null,     -- mapActionCode  
   Null,     -- mapErrorCode  
   ss.Sender_Id,  
   s.Sponsor_Id,  
   sAdd.PrimaryStreet,  
   sAdd.SecondaryStreet,  
   sAdd.City,  
   sAdd.County,  
   sAdd.State,  
   sAdd.PostalCode,  
   sAdd.CountryCode,  
   s.Name,  
   s.TaxID,  
   s.GroupIdentifier,  
   s.MarketSegment  
  From iMaxSponsor s  
  Inner Join iMaxSponsors ss  
   On s.mapJobID = ss.mapJobID  
   And s.Sponsors_Id = ss.Sponsors_Id  
  Left Join iMaxAddress sAdd  
   On s.mapJobID = sAdd.mapJobID  
   And s.Sponsor_Id = sAdd.ReferenceID  
   And sAdd.ReferenceIDTypeID = 3  
  Where s.mapJobID = @intX01JobID  
   And s.GroupIdentifier In   
   (  
     Select Distinct GroupID From mapBFVBHostingGroupConfig GC
     Inner Join mapJobsRegistry JRJob
	 On	JRJob.mapJobsId = @intJobId
	 And JRJob.KeyValue	= 'SubmitmapJobsID'
     Where mapJobID = JRJob.Value And Active = 1  
   )  
  
  Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)  
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
  
  /******************************************************************  
  Populate DataIOiMaxContract  
  *******************************************************************/  
  Set @varLogMsg = 'Populate DataIOiMaxContract'  
  
  Insert Into DataIOiMaxContract (  
   mapJobID,  
   mapJobRunLogID,  
   mapDirectionFlag,  
   mapSystemID,  
   mapClientID,  
   mapRecordType,  
   mapActionCode,  
   mapErrorCode,  
   ContractId,  
   SponsorId,  
   BeforeAfterIndicator,  
   SubscriberID,  
   TransactionType,  
   AutomationUUID)  
  Select  
   @intJobID,   -- mapJobID  
   @intJobRunLogID, -- mapJobRunLogID  
   @intDirectionFlag, -- mapDirectionFlag  
   @intSystemID,  -- mapSystemID  
   @intClientID,  -- mapClientID  
   Null,    -- mapRecordType  
   Null,    -- mapActionCode  
   Null,    -- mapErrorCode  
   c.Contract_Id,  
   cs.Sponsor_Id,  
   c.BeforeAfterIndicator,  
   c.SubscriberID,  
   md.TransactionType,  
   md.AutomationUUID  
  From iMaxContract c  
  Inner Join iMaxContracts cs  
   On c.mapJobID = cs.mapJobID  
   And c.Contracts_Id = cs.Contracts_Id  
  Inner Join DataIOiMaxSponsor s  
   On cs.mapJobID = @intX01JobID  
   And s.mapJobID = @intJobID  
   And cs.Sponsor_Id = s.SponsorId  
  Left Join iMaxMetaData md  
   On c.mapJobID = md.mapJobID  
   And c.Contract_Id = md.ReferenceID  
   And md.ReferenceIDTypeID = 19  
  Where c.mapJobID = @intX01JobID  
  
  Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)  
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
  
  /******************************************************************  
  Populate DataIOiMaxMember  
  *******************************************************************/  
  Set @varLogMsg = 'Populate DataIOiMaxMember'  
  
  Insert Into DataIOiMaxMember (  
   mapJobID,  
   mapJobRunLogID,  
   mapDirectionFlag,  
   mapSystemID,  
   mapClientID,  
   mapRecordType,  
   mapActionCode,  
   mapErrorCode,  
   MemberId,  
   ContractId,  
   TransactionType,  
   AutomationUUID,  
   PrimaryStreet,  
   SecondaryStreet,  
   City,  
   County,  
   State,  
   PostalCode,  
   CountryCode,  
   FirstName,  
   MiddleName,  
   LastName,  
   Suffix,  
   MaidenName,  
   Relationship,  
   BFUniqueID,  
   PayrollID,  
   CarrierMemberID,  
   AltMemberID,  
   SSN,  
   Gender,  
   PersonType,  
   BirthDate,  
   DeceasedDate,  
   MaritalStatus,  
   Ethnicity,  
   EffectiveChangeDate,  
   EmploymentStatus,  
   BenefitStatus,  
   LanguageIndicator,  
   LanguageUsage,  
   HandicapIndicator,  
   TobaccoUsage,  
   TobaccoUsageAnswerDate,  
   TobaccoCessationProgramValue,  
   TobaccoCessationProgramStartDate,  
   TobaccoCessationProgramEndDate,  
   TobaccoCessationProgramCompletionDate,  
   StudentStatus,  
   CurrentTermStartDate,  
   CurrentTermEndDate,  
   CreditHours,  
   GradingPeriod,  
   StudentType,  
   Occupation,  
   EEOC,  
   EarningsAmount,  
   EarningsClass,  
   EarningsEffectiveDate,  
   PayPeriod,  
   HoursWorked,  
   HireDate,  
   AdjustedServiceDate,  
   TermDate,  
   TermReason,  
   WorkState,  
   WorkZip,  
   EmployerProvidesCoverage,  
   EmployeeEligibleForCoverage,  
   MinimumPlanOffered,  
   MinimumPlanCost,  
   PersonsCovered)  
  Select  
   @intJobID,   -- mapJobID  
   @intJobRunLogID, -- mapJobRunLogID  
   @intDirectionFlag, -- mapDirectionFlag  
   @intSystemID,  -- mapSystemID  
   @intClientID,  -- mapClientID  
   Null,    -- mapRecordType  
   Null,    -- mapActionCode  
   Null,    -- mapErrorCode  
   me.Member_Id,  
   me.Contract_Id,  
   md.TransactionType,  
   md.AutomationUUID,  
   mAdd.PrimaryStreet,  
   mAdd.SecondaryStreet,  
   mAdd.City,  
   mAdd.County,  
   mAdd.State,  
   mAdd.PostalCode,  
   mAdd.CountryCode,  
   fName.text,   --FirstName  
   mName.text,   --MiddleName  
   lName.text,   --LastName  
   suff.text,   --Suffix  
   MaidenName,  
   Relationship,  
   BFUniqueID,  
   PayrollID,  
   memId.text,   --CarrierMemberID  
   altId.text,   --AltMemberID  
   ssn.text,   --SSN  
   g.text,    --Gender  
   me.PersonType,  
   bd.text,   --BirthDate  
   me.DeceasedDate,  
   me.MaritalStatus,  
   me.Ethnicity,  
   me.EffectiveChangeDate,  
   me.EmploymentStatus,  
   me.BenefitStatus,  
   me.LanguageIndicator,  
   me.LanguageUsage,  
   me.HandicapIndicator,  
   tu.text,  
   tu.AnswerDate,  
   tp.Value,  
   tp.StartDate,  
   tp.EndDate,  
   tp.CompletionDate,  
   me.StudentStatus,  
   me.CurrentTermStartDate,  
   me.CurrentTermEndDate,  
   me.CreditHours,  
   me.GradingPeriod,  
   me.StudentType,  
   me.Occupation,  
   me.EEOC,  
   me.EarningsAmount,  
   me.EarningsClass,  
   me.EarningsEffectiveDate,  
   me.PayPeriod,  
   me.HoursWorked,  
   me.HireDate,  
   me.AdjustedServiceDate,  
   me.TermDate,  
   me.TermReason,  
   me.WorkState,  
   me.WorkZip,  
   le.EmployerProvidesCoverage,  
   le.EmployeeEligibleForCoverage,  
   le.MinimumPlanOffered,  
   le.MinimumPlanCost,  
   le.PersonsCovered  
  From iMaxMember me  
  Inner Join DataIOiMaxContract c  
   On me.mapJobID = @intX01JobID  
   And c.mapJobID = @intJobID  
   And me.Contract_Id = c.ContractId  
  Left Join iMaxAddress mAdd  
   On me.mapJobID = mAdd.mapJobID  
   And me.Member_Id = mAdd.ReferenceID  
   And mAdd.ReferenceIDTypeID = 4  
  Left Join iMaxPreviousAttributeString fName  
   On me.mapJobID = fName.mapJobID  
   And me.Member_Id = fName.ReferenceID  
   And fName.ReferenceIDTypeID = 10  
  Left Join iMaxPreviousAttributeString mName  
   On me.mapJobID = mName.mapJobID  
   And me.Member_Id = mName.ReferenceID  
   And mName.ReferenceIDTypeID = 14  
  Left Join iMaxPreviousAttributeString lName  
   On me.mapJobID = lName.mapJobID  
   And me.Member_Id = lName.ReferenceID  
   And lName.ReferenceIDTypeID = 12  
  Left Join iMaxPreviousAttributeString suff  
   On me.mapJobID = suff.mapJobID  
   And me.Member_Id = suff.ReferenceID  
   And suff.ReferenceIDTypeID = 16  
  Left Join iMaxPreviousAttributeString memId  
   On me.mapJobID = memId.mapJobID  
   And me.Member_Id = memId.ReferenceID  
   And memId.ReferenceIDTypeID = 13  
  Left Join iMaxPreviousAttributeString altId  
   On me.mapJobID = altId.mapJobID  
   And me.Member_Id = altId.ReferenceID  
   And altId.ReferenceIDTypeID = 8  
  Left Join iMaxPreviousAttributeString ssn  
   On me.mapJobID = ssn.mapJobID  
   And me.Member_Id = ssn.ReferenceID  
   And ssn.ReferenceIDTypeID = 15  
  Left Join iMaxPreviousAttributeString g  
   On me.mapJobID = g.mapJobID  
   And me.Member_Id = g.ReferenceID  
   And g.ReferenceIDTypeID = 11  
  Left Join iMaxPreviousAttributeString bd  
   On me.mapJobID = bd.mapJobID  
   And me.Member_Id = bd.ReferenceID  
   And bd.ReferenceIDTypeID = 9  
  Left Join iMaxMetaData md  
   On me.mapJobID = md.mapJobID  
   And me.Member_Id = md.ReferenceID  
   And md.ReferenceIDTypeID = 20  
  Left Join iMaxLookBackEligibility le  
   On me.mapJobID = le.mapJobID  
   And me.Member_Id = le.Member_Id  
  Left Join iMaxTobaccoUsage tu  
   On me.mapJobID = tu.mapJobID  
   And me.Member_Id = tu.Member_Id  
  Left Join iMaxTobaccoCessationProgram tp  
   On me.mapJobID = tp.mapJobID  
   And me.Member_Id = tp.Member_Id  
  Where me.mapJobID = @intX01JobID  
--   And me.Relationship = 'SUBSCRIBER'  
  
  Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)  
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
  
  /******************************************************************  
  Populate DataIOiMaxPhoneNumber  
  *******************************************************************/  
  Set @varLogMsg = 'Populate DataIOiMaxPhoneNumber'  
  
  Insert Into DataIOiMaxPhoneNumber (  
   mapJobID,  
   mapJobRunLogID,  
   mapDirectionFlag,  
   mapSystemID,  
   mapClientID,  
   mapRecordType,  
   mapActionCode,  
   mapErrorCode,  
   PhoneNumberType,  
   PhoneNumber,  
   BeneficiaryId,  
   EmergencyContactId,  
   MemberId,  
   SchoolId,  
   ResponsiblePartyId)  
  Select  
   @intJobID,   -- mapJobID  
   @intJobRunLogID, -- mapJobRunLogID  
   @intDirectionFlag, -- mapDirectionFlag  
   @intSystemID,  -- mapSystemID  
   @intClientID,  -- mapClientID  
   Null,    -- mapRecordType  
   Null,    -- mapActionCode  
   Null,    -- mapErrorCode  
   pn.type,  
   pn.text,  
   Case pn.ReferenceIDTypeID When 21 Then pn.ReferenceID End,  
   Case pn.ReferenceIDTypeID When 22 Then epn.EmergencyContact_Id End,  
   Case pn.ReferenceIDTypeID When 23 Then mpn.Member_Id End,  
   Case pn.ReferenceIDTypeID When 24 Then spn.School_Id End,  
   Case pn.ReferenceIDTypeID When 30 Then rppn.ResponsibleParty_Id End  
  From iMaxPhoneNumber pn  
  Left Join iMaxEmergencyContactPhoneNumbers epn  
   On pn.mapJobID = epn.mapJobID  
   And pn.ReferenceID = epn.PhoneNumbers_Id  
   And pn.ReferenceIDTypeID = 22  
  Left Join iMaxMemberPhoneNumbers mpn  
   On pn.mapJobID = mpn.mapJobID  
   And pn.ReferenceID = mpn.PhoneNumbers_Id  
   And pn.ReferenceIDTypeID = 23  
  Left Join iMaxSchoolPhoneNumbers spn  
   On pn.mapJobID = spn.mapJobID  
   And pn.ReferenceID = spn.PhoneNumbers_Id  
   And pn.ReferenceIDTypeID = 24  
  Left Join iMaxResponsiblePartyPhoneNumbers rppn  
   On pn.mapJobID = rppn.mapJobID  
   And pn.ReferenceID = rppn.PhoneNumbers_Id  
   And pn.ReferenceIDTypeID = 30  
  Where pn.mapJobID = @intX01JobID  
  
  Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)  
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
  
  /******************************************************************  
  Populate DataIOiMaxCarrier  
  *******************************************************************/  
  Set @varLogMsg = 'Populate DataIOiMaxCarrier'  
  
  Insert Into DataIOiMaxCarrierIdentifier (  
   mapJobID,  
   mapJobRunLogID,  
   mapDirectionFlag,  
   mapSystemID,  
   mapClientID,  
   mapRecordType,  
   mapActionCode,  
   mapErrorCode,  
   CarrierIdentifiersId,  
   BenefitId,  
   PlanId,  
   PlanEffectiveDate,  
   GroupId,  
   GroupEffectiveDate,
   OriginalPolicyNumber,
   DivisionNumber)  
/*
  Select  
   @intJobID,   -- mapJobID  
   @intJobRunLogID, -- mapJobRunLogID  
   @intDirectionFlag, -- mapDirectionFlag  
   @intSystemID,  -- mapSystemID  
   @intClientID,  -- mapClientID  
   Null,    -- mapRecordType  
   Null,    -- mapActionCode  
   Null,    -- mapErrorCode  
   iCiPlan.CarrierIdentifiers_Id,  
   iCid.Benefit_Id,  
   iCiPlan.Value As PlanId,  
   iCiPlan.EffectiveDate As PlanEffectiveDate,  
   iCiGroup.Value As GroupId,  
   iCiGroup.EffectiveDate As GroupEffectiveDate,
   iciPolicy.Value as OriginalPolicyNumber,
   iciDivision.Value as DivisionNumber
  From iMaxCarrierIdentifier iCiPlan  
  Inner Join iMaxCarrierIdentifier iCiGroup  
   On iCiGroup.mapJobID = iciPlan.mapJobId  
   And iCiGroup.CarrierIdentifiers_Id = iciPlan.CarrierIdentifiers_Id  
   And iCiGroup.Name = 'GROUP_NBR'  
  Inner Join iMaxCarrierIdentifiers iCid  
   On iCid.mapJobID = iciPlan.mapJobId  
   And icid.CarrierIdentifiers_Id = iciPlan.CarrierIdentifiers_Id  
  Left Join iMaxCarrierIdentifier iciPolicy
   On iciPolicy.mapJobID = iciPlan.mapJobId    
   And iciPolicy.CarrierIdentifiers_Id = iciPlan.CarrierIdentifiers_Id    
   And iciPolicy.Name = 'ORG_POLICY_NBR' 
  Left Join iMaxCarrierIdentifier iciDivision
   On iciDivision.mapJobID = iciPlan.mapJobId    
   And iciDivision.CarrierIdentifiers_Id = iciPlan.CarrierIdentifiers_Id    
   And iciDivision.Name = 'DIVISION_NBR'   
  Where iciPlan.mapjobid = @intX01JobID  
   And iCiPlan.Name = 'PLAN_ID'  
*/
  Select  
		@intJobID,   -- mapJobID  
		@intJobRunLogID, -- mapJobRunLogID  
		@intDirectionFlag, -- mapDirectionFlag  
		@intSystemID,  -- mapSystemID  
		@intClientID,  -- mapClientID  
		Null,    -- mapRecordType  
		Null,    -- mapActionCode  
		Null,    -- mapErrorCode  
		iCi.CarrierIdentifiers_Id,  
		iCid.Benefit_Id,  
		Max (Case When iCi.Name = 'PLAN_ID'  Then iCi.Value End),
		Max (Case When iCi.Name = 'PLAN_ID'  Then iCi.EffectiveDate End),
		Max (Case When iCi.Name = 'GROUP_NBR'  Then iCi.Value End),
		Max (Case When iCi.Name = 'GROUP_NBR'  Then iCi.EffectiveDate End),
		Max (Case When iCi.Name = 'ORG_POLICY_NBR'  Then iCi.Value End),
		Max (Case When iCi.Name = 'DIVISION_NBR'  Then iCi.Value End)
	From iMaxCarrierIdentifier iCi
	Inner Join iMaxCarrierIdentifiers iCid  
		On	iCid.mapJobID = @intX01JobID
		And icid.CarrierIdentifiers_Id = ici.CarrierIdentifiers_Id  
	Where ici.mapjobid = @intX01JobID
	Group By
		iCi.CarrierIdentifiers_Id,  
		iCid.Benefit_Id
  
  Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)  
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
  
  /******************************************************************  
  Populate DataIOiMaxBenefit  
  *******************************************************************/  
  Set @varLogMsg = 'Populate DataIOiMaxBenefit'  
  
  Insert Into DataIOiMaxBenefit (  
   mapJobID,  
   mapJobRunLogID,  
   mapDirectionFlag,  
   mapSystemID,  
   mapClientID,  
   mapRecordType,  
   mapActionCode,  
   mapErrorCode,  
   BenefitId,  
   MemberId,  
   BenefitType,  
   ProductType,  
   TransactionType,  
   CoverageIndicator,  
   ProductID,  
   CoverageLevel,  
   CoverageAmount,  
   RequestedCoverageAmount,  
   SignatureDate,  
   OriginalEffectiveDate,  
   CoverageEffectiveDate,  
   CoverageEndDate,  
   LifeEventType,  
   LifeEventDate,  
   PCPCode,  
   PCPName,  
   PCPEffectiveDate,  
   OBGYNCode,  
   OBGYNName,  
   OBGYNEffectiveDate,  
   EnrollmentStatus,  
   PreExclusionPeriod,  
   PreExclusionLength,  
   PreExclusionUnits,  
   PreExclusionEndDate,  
   PreTaxIndicator,  
   CardsRequested,  
   SalaryMultiplier,  
   COBRAQualifyingEventType,  
   COBRAQualifyingEventDate,  
   COBRAEligibilityStart,  
   COBRAEligibilityEnd,  
   HealthAssessmentCompletionIndicator,  
   HealthAssessmentCompletionDate,  
   TotalCost,  
   SponsorCost,  
   MemberCost)  
  Select Distinct
   @intJobID,   -- mapJobID  
   @intJobRunLogID, -- mapJobRunLogID  
   @intDirectionFlag, -- mapDirectionFlag  
   @intSystemID,  -- mapSystemID  
   @intClientID,  -- mapClientID  
   Null,    -- mapRecordType  
   Null,    -- mapActionCode  
   Null,    -- mapErrorCode  
   B.Benefit_Id,  
   Be.Member_Id,  
   B.BenefitType,  
   B.ProductType,  
   B.TransactionType,  
   B.CoverageIndicator,  
   B.ProductID,  
   B.CoverageLevel,  
   B.CoverageAmount,  
   B.RequestedCoverageAmount,  
   B.SignatureDate,  
   B.OriginalEffectiveDate,  
   B.CoverageEffectiveDate,  
   B.CoverageEndDate,  
   Le.EventType,  
   Le.EventDate,  
   PCP.Code,  
   PCP.Name,  
   PCP.EffectiveDate,  
   OBGYN.Code,  
   OBGYN.Name,  
   OBGYN.EffectiveDate,  
   B.EnrollmentStatus,  
   Pre.Period,  
   Pre.Length,  
   Pre.Units,  
   Pre.EndDate,  
   B.PreTaxIndicator,  
   B.CardsRequested,  
   B.SalaryMultiplier,  
   CBR.QualifyingEventType,  
   CBR.QualifyingEventDate,  
   CBR.EligibilityStart,  
   CBR.EligibilityEnd,  
   Ha.CompletionIndicator,  
   Ha.CompletionIndicator,  
   Prem.TotalCost,  
   Prem.SponsorCost,  
   Prem.MemberCost  
  From imaxbenefit B
/*
  Inner Join mapJobsRegistry JRGroup
	On	JRGroup.mapJobsId = @intJobId
	And JRGroup.KeyValue = 'esoProductGroup'
*/
  Inner Join mapJobsRegistry JRPol
	On	JRPol.mapJobsId = @intJobId
	And JRPol.KeyValue	= 'esoPolicyNumber'
  Inner Join mapJobsRegistry JRJob
	On	JRJob.mapJobsId = @intJobId
	And JRJob.KeyValue	= 'SubmitmapJobsID'
  Inner Join mapBFVBHostingGroupConfig c  
	On	C.mapJobID = JRJob.Value
	And C.PolicyNumber = JRPol.Value
--	And C.ProductGroup = JRGroup.Value
	And	c.Active = 1
	 And (   B.BenefitType = C.ProductGroup  
		  or B.BenefitType = C.ProductConversionValue)
  Inner Join iMaxBenefits Be  
   On Be.mapJobID = B.mapJobID  
   And Be.Benefits_Id = B.Benefits_Id  
  Left Join iMaxLifeEvent LE  
   On Le.mapJobID = B.mapJobID  
   And Le.Benefit_Id = B.Benefit_Id  
  Left Join iMaxPCP PCP  
   On PCP.mapJobID = B.mapJobID  
   And PCP.Benefit_Id = B.Benefit_Id  
  Left Join iMaxOBGYN OBGYN  
   On OBGYN.mapJobID = B.mapJobID  
   And OBGYN.Benefit_Id = B.Benefit_Id  
  Left Join iMaxPreExclusion Pre  
   On Pre.mapJobId = B.mapJobId  
   And Pre.Benefit_Id = B.Benefit_Id  
  Left Join iMaxCOBRA Cbr  
   On Cbr.mapJobId = B.mapJobId  
   And Cbr.Benefit_Id = B.Benefit_Id  
  Left Join iMaxHealthAssessment Ha  
   On Ha.mapJobId = B.mapJobId  
   And Ha.Benefit_Id = B.Benefit_Id  
  Left Join iMaxPremium Prem  
   On Prem.mapJobId = B.mapJobId  
   And Prem.Benefit_Id = B.Benefit_Id  
  Where B.mapJobId = @intX01JobID  
  
  Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)  
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
  
  /******************************************************************  
  Populate DataIOiMaxBenefit  
  *******************************************************************/  
  Set @varLogMsg = 'Populate DataIOiMaxBenefit'  
  
  Insert Into DataIOiMaxCategory (  
   mapJobID,  
   mapJobRunLogID,  
   mapDirectionFlag,  
   mapSystemID,  
   mapClientID,  
   mapRecordType,  
   mapActionCode,  
   mapErrorCode,  
   MemberId,  
   CategoriesId,  
   Name,  
   Value,  
   EffectiveDate)  
  Select   
   @intJobID,   -- mapJobID  
   @intJobRunLogID, -- mapJobRunLogID  
   @intDirectionFlag, -- mapDirectionFlag  
   @intSystemID,  -- mapSystemID  
   @intClientID,  -- mapClientID  
   Null,    -- mapRecordType  
   Null,    -- mapActionCode  
   Null,    -- mapErrorCode  
   Cas.Member_Id,  
   Ca.Categories_Id,  
   Ca.Name,  
   Ca.Value,  
   Ca.EffectiveDate  
  From iMaxCategory Ca  
  Inner Join iMaxCategories Cas  
   On Cas.mapJobId = Ca.mapJobId  
   And Cas.Categories_Id= Ca.Categories_Id  
  Where Ca.mapjobid = @intX01JobID  
  
  Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)  
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
  
  /******************************************************************  
  Populate DataIOiMaxBeneficiary  
  *******************************************************************/  
  Set @varLogMsg = 'Populate DataIOiMaxBeneficiary'  
  
  Insert Into DataIOiMaxBeneficiary (  
   mapJobID,  
   mapJobRunLogID,  
   mapDirectionFlag,  
   mapSystemID,  
   mapClientID,  
   mapRecordType,  
   mapActionCode,  
   mapErrorCode,  
   BeneficiaryId,  
   Name,  
   PrimaryIndicator,  
   Type,  
   Relationship,  
   BirthDate,  
   AllocationPercentage,  
   TaxID,  
   Title,  
   TrustDate,  
   BenefitId)  
  Select   
   @intJobID,   -- mapJobID  
   @intJobRunLogID, -- mapJobRunLogID  
   @intDirectionFlag, -- mapDirectionFlag  
   @intSystemID,  -- mapSystemID  
   @intClientID,  -- mapClientID  
   Null,    -- mapRecordType  
   Null,    -- mapActionCode  
   Null,    -- mapErrorCode  
   Beneficiary_Id,  
   Name,  
   PrimaryIndicator,  
   Type,  
   Relationship,  
   BirthDate,  
   AllocationPercentage,  
   TaxID,  
   Title,  
   TrustDate,  
   Benefit_Id  
  From iMaxBeneficiary Be  
  Where Be.mapjobid = @intX01JobID  
  
  Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)  
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg  
  
 End Try  
 Begin Catch  
  
  --Get the SP name  
  Select @varSPName = object_name(@@procid)  
  
  -- Store the Error Message in the var  
  Select @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar)  
  
  --This will Raise the Error with the SP Name :: Error Message Set Above  
  Set @varMessage = @varSPName + ' :: ' + IsNull (@varMessage,'')  
  
  RaisError(@varMessage, 16, 1)  
  
 End Catch;  
End  


go
dba.stagetodbo
go
