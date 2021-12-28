create procedure stage.sp_DataIO_Move_iMax_to_DataIO_iMax
(
	@intClientID		int,
	@intJobID			int,
	@intSystemID		int,
	@intDirectionFlag	int
)
AS

/*************************************************************************
Purpose :	Moves data from iMaxxxx tables to the DataIOiMaxxxx tables
Inputs	:	
Returns	:	
Created	:	10/16/2013
History	:	Jeremy Gannaway		03/12/2014		QC# 190066
			-Added 'Populate DataIOiMaxPhoneNumber' section
			
			Richard Collins     09/26/2014      QC# 196735
			-Added exclusion criteria to filter out spouse records received

**************************************************************************
DECLARE @intClientID		int = 30000
DECLARE @intJobID			int = 3146
DECLARE @intSystemID		int = 1
DECLARE @intDirectionFlag	int = 1

EXEC sp_DataIO_Move_iMax_to_DataIO_iMax
	@intClientID, @intJobID, @intSystemID, @intDirectionFlag
*************************************************************************/
DECLARE	@varMessage	varchar(255)
DECLARE	@varLogMsg	varchar(255)
DECLARE @vcRegValue varchar(255)
DECLARE	@varSPName	varchar(50) = 'sp_DataIO_Move_iMax_to_DataIO_iMax'
DECLARE @intJobRunLogID int
DECLARE @intX01JobId int = 3147

BEGIN TRY

/******************************************************************
   Get JobRunLogID
*******************************************************************/
EXEC sp_mapGetDBRegValue @intClientID,
       @intJobID,
       'CurrentJobRunLogID',
       @vcRegValue OUTPUT

SET @intJobRunLogID = @vcRegValue

/******************************************************************
  Populate DataIOiMaxFileMetaData
*******************************************************************/
SET @varLogMsg = 'Populate DataIOiMaxFileMetaData'

INSERT INTO DataIOiMaxFileMetaData
(
	 mapJobID
	,mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode
	
	,FileName
	,FileType
	,FileVersion
	,FileID
	,FileSeqNumber
	,SponsorCount
	,ContractCount
	,SenderID
	,SentDate
	,SentTime
	,ReceiverID
	,ReceivedDate
	,ReceivedTime
	,BatchControlNumber
	,SponsorCarrierID
	,MaintenanceType
	,UsageInd
)
SELECT
	 @intJobID														-- mapJobID
	,@intJobRunLogID												-- mapJobRunLogID
	,@intDirectionFlag												-- mapDirectionFlag
	,@intSystemID													-- mapSystemID
	,@intClientID													-- mapClientID
	,NULL															-- mapRecordType
	,NULL															-- mapActionCode
	,NULL															-- mapErrorCode

	,FileName
	,FileType
	,FileVersion
	,FileID
	,FileSeqNumber
	,SponsorCount
	,ContractCount
	,SenderID
	,SentDate
	,SentTime
	,ReceiverID
	,ReceivedDate
	,ReceivedTime
	,BatchControlNumber
	,SponsorCarrierID
	,MaintenanceType
	,UsageInd
FROM iMaxFileMetaData
WHERE mapJobID = @intX01JobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
  Populate DataIOiMaxSponsor
*******************************************************************/
SET @varLogMsg = 'Populate DataIOiMaxSponsor'

INSERT INTO DataIOiMaxSponsor
(
	 mapJobID
	,mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode

	,SenderId
	,SponsorId
	,PrimaryStreet
	,SecondaryStreet
	,City
	,County
	,State
	,PostalCode
	,CountryCode
	,Name
	,TaxID
	,GroupIdentifier
	,MarketSegment
)
SELECT
	 @intJobID														-- mapJobID
	,@intJobRunLogID												-- mapJobRunLogID
	,@intDirectionFlag												-- mapDirectionFlag
	,@intSystemID													-- mapSystemID
	,@intClientID													-- mapClientID
	,NULL															-- mapRecordType
	,NULL															-- mapActionCode
	,NULL															-- mapErrorCode
	
	,ss.Sender_Id
	,s.Sponsor_Id
	,sAdd.PrimaryStreet
	,sAdd.SecondaryStreet
	,sAdd.City
	,sAdd.County
	,sAdd.State
	,sAdd.PostalCode
	,sAdd.CountryCode
	,s.Name
	,s.TaxID
	,s.GroupIdentifier
	,s.MarketSegment
FROM iMaxSponsor s
	INNER JOIN iMaxSponsors ss
		ON s.mapJobID = ss.mapJobID
		AND s.Sponsors_Id = ss.Sponsors_Id		
	LEFT JOIN iMaxAddress sAdd
		ON s.mapJobID = sAdd.mapJobID
		AND s.Sponsor_Id = sAdd.ReferenceID
		AND sAdd.ReferenceIDTypeID = 3
WHERE s.mapJobID = @intX01JobID
	AND s.GroupIdentifier IN (	SELECT GroupID
								FROM mapJobVBGroup
								WHERE mapJobID = @intJobID
									AND Active = 1)

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
  Populate DataIOiMaxContract
*******************************************************************/
SET @varLogMsg = 'Populate DataIOiMaxContract'

INSERT INTO DataIOiMaxContract
(
	 mapJobID
	,mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode
	
	,ContractId
	,SponsorId
	,BeforeAfterIndicator
	,SubscriberID	
	,TransactionType
	,AutomationUUID
)
SELECT
	 @intJobID														-- mapJobID
	,@intJobRunLogID												-- mapJobRunLogID
	,@intDirectionFlag												-- mapDirectionFlag
	,@intSystemID													-- mapSystemID
	,@intClientID													-- mapClientID
	,NULL															-- mapRecordType
	,NULL															-- mapActionCode
	,NULL															-- mapErrorCode

	,c.Contract_Id
	,cs.Sponsor_Id
	,c.BeforeAfterIndicator
	,c.SubscriberID
	,md.TransactionType
	,md.AutomationUUID
FROM iMaxContract c
	INNER JOIN iMaxContracts cs
		ON c.mapJobID = cs.mapJobID
		AND c.Contracts_Id = cs.Contracts_Id	
	INNER JOIN DataIOiMaxSponsor s
		ON cs.mapJobID = @intX01JobID
		AND s.mapJobID = @intJobID
		AND cs.Sponsor_Id = s.SponsorId
	LEFT JOIN iMaxMetaData md
		ON c.mapJobID = md.mapJobID
		AND c.Contract_Id = md.ReferenceID
		AND md.ReferenceIDTypeID = 19
WHERE c.mapJobID = @intX01JobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
  Populate DataIOiMaxMember
*******************************************************************/
SET @varLogMsg = 'Populate DataIOiMaxMember'

INSERT INTO DataIOiMaxMember
(
	 mapJobID
	,mapJobRunLogID
	,mapDirectionFlag
	,mapSystemID
	,mapClientID
	,mapRecordType
	,mapActionCode
	,mapErrorCode

	,MemberId
	,ContractId
	,TransactionType
	,AutomationUUID
	,PrimaryStreet
	,SecondaryStreet
	,City
	,County
	,State
	,PostalCode
	,CountryCode
	,FirstName
	,MiddleName
	,LastName
	,Suffix
	,MaidenName
	,Relationship
	,BFUniqueID
	,PayrollID
	,CarrierMemberID
	,AltMemberID
	,SSN
	,Gender
	,PersonType
	,BirthDate
	,DeceasedDate
	,MaritalStatus
	,Ethnicity
	,EffectiveChangeDate
	,EmploymentStatus
	,BenefitStatus
	,LanguageIndicator
	,LanguageUsage
	,HandicapIndicator
	,TobaccoUsage
	,TobaccoUsageAnswerDate
	,TobaccoCessationProgramValue
	,TobaccoCessationProgramStartDate
	,TobaccoCessationProgramEndDate
	,TobaccoCessationProgramCompletionDate
	,StudentStatus
	,CurrentTermStartDate
	,CurrentTermEndDate
	,CreditHours
	,GradingPeriod
	,StudentType
	,Occupation
	,EEOC
	,EarningsAmount
	,EarningsClass
	,EarningsEffectiveDate
	,PayPeriod
	,HoursWorked
	,HireDate
	,AdjustedServiceDate
	,TermDate
	,TermReason
	,WorkState
	,WorkZip	
	,EmployerProvidesCoverage
	,EmployeeEligibleForCoverage
	,MinimumPlanOffered
	,MinimumPlanCost
	,PersonsCovered
)
SELECT
	 @intJobID														-- mapJobID
	,@intJobRunLogID												-- mapJobRunLogID
	,@intDirectionFlag												-- mapDirectionFlag
	,@intSystemID													-- mapSystemID
	,@intClientID													-- mapClientID
	,NULL															-- mapRecordType
	,NULL															-- mapActionCode
	,NULL															-- mapErrorCode
	
	,me.Member_Id
	,me.Contract_Id
	,md.TransactionType
	,md.AutomationUUID
	,mAdd.PrimaryStreet
	,mAdd.SecondaryStreet
	,mAdd.City
	,mAdd.County
	,mAdd.State
	,mAdd.PostalCode
	,mAdd.CountryCode
	,fName.text			--FirstName
	,mName.text			--MiddleName
	,lName.text			--LastName
	,suff.text			--Suffix
	,MaidenName
	,Relationship
	,BFUniqueID
	,PayrollID
	,memId.text			--CarrierMemberID
	,altId.text			--AltMemberID
	,ssn.text			--SSN
	,g.text				--Gender
	,me.PersonType
	,bd.text			--BirthDate
	,me.DeceasedDate
	,me.MaritalStatus
	,me.Ethnicity
	,me.EffectiveChangeDate
	,me.EmploymentStatus
	,me.BenefitStatus
	,me.LanguageIndicator
	,me.LanguageUsage
	,me.HandicapIndicator
	,tu.text
	,tu.AnswerDate
	,tp.Value
	,tp.StartDate
	,tp.EndDate
	,tp.CompletionDate
	,me.StudentStatus
	,me.CurrentTermStartDate
	,me.CurrentTermEndDate
	,me.CreditHours
	,me.GradingPeriod
	,me.StudentType
	,me.Occupation
	,me.EEOC
	,me.EarningsAmount
	,me.EarningsClass
	,me.EarningsEffectiveDate
	,me.PayPeriod
	,me.HoursWorked
	,me.HireDate
	,me.AdjustedServiceDate
	,me.TermDate
	,me.TermReason
	,me.WorkState
	,me.WorkZip	
	,le.EmployerProvidesCoverage
	,le.EmployeeEligibleForCoverage
	,le.MinimumPlanOffered
	,le.MinimumPlanCost
	,le.PersonsCovered
FROM iMaxMember me
	INNER JOIN DataIOiMaxContract c
		ON me.mapJobID = @intX01JobID
		AND c.mapJobID = @intJobID
		AND me.Contract_Id = c.ContractId
	LEFT JOIN iMaxAddress mAdd
		ON me.mapJobID = mAdd.mapJobID
		AND me.Member_Id = mAdd.ReferenceID
		AND mAdd.ReferenceIDTypeID = 4
	LEFT JOIN iMaxPreviousAttributeString fName
		ON me.mapJobID = fName.mapJobID
		AND me.Member_Id = fName.ReferenceID
		AND fName.ReferenceIDTypeID = 10
	LEFT JOIN iMaxPreviousAttributeString mName
		ON me.mapJobID = mName.mapJobID
		AND me.Member_Id = mName.ReferenceID
		AND mName.ReferenceIDTypeID = 14
	LEFT JOIN iMaxPreviousAttributeString lName
		ON me.mapJobID = lName.mapJobID
		AND me.Member_Id = lName.ReferenceID
		AND lName.ReferenceIDTypeID = 12
	LEFT JOIN iMaxPreviousAttributeString suff
		ON me.mapJobID = suff.mapJobID
		AND me.Member_Id = suff.ReferenceID
		AND suff.ReferenceIDTypeID = 16
	LEFT JOIN iMaxPreviousAttributeString memId
		ON me.mapJobID = memId.mapJobID
		AND me.Member_Id = memId.ReferenceID
		AND memId.ReferenceIDTypeID = 13
	LEFT JOIN iMaxPreviousAttributeString altId
		ON me.mapJobID = altId.mapJobID
		AND me.Member_Id = altId.ReferenceID
		AND altId.ReferenceIDTypeID = 8
	LEFT JOIN iMaxPreviousAttributeString ssn
		ON me.mapJobID = ssn.mapJobID
		AND me.Member_Id = ssn.ReferenceID
		AND ssn.ReferenceIDTypeID = 15
	LEFT JOIN iMaxPreviousAttributeString g
		ON me.mapJobID = g.mapJobID
		AND me.Member_Id = g.ReferenceID
		AND g.ReferenceIDTypeID = 11
	LEFT JOIN iMaxPreviousAttributeString bd
		ON me.mapJobID = bd.mapJobID
		AND me.Member_Id = bd.ReferenceID
		AND bd.ReferenceIDTypeID = 9
	LEFT JOIN iMaxMetaData md
		ON me.mapJobID = md.mapJobID
		AND me.Member_Id = md.ReferenceID
		AND md.ReferenceIDTypeID = 20
	LEFT JOIN iMaxLookBackEligibility le
		ON me.mapJobID = le.mapJobID
		AND me.Member_Id = le.Member_Id
	LEFT JOIN iMaxTobaccoUsage tu
		ON me.mapJobID = tu.mapJobID
		AND me.Member_Id = tu.Member_Id
	LEFT JOIN iMaxTobaccoCessationProgram tp
		ON me.mapJobID = tp.mapJobID
		AND me.Member_Id = tp.Member_Id		
WHERE me.mapJobID = @intX01JobID
--QC #196735
--Filter out any non-subscriber records, specifically SPOUSE records
AND me.Relationship = 'SUBSCRIBER'
--END QC #196735

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
  Populate DataIOiMaxPhoneNumber
*******************************************************************/
SET @varLogMsg = 'Populate DataIOiMaxPhoneNumber'

INSERT INTO [DataIOiMaxPhoneNumber]
(
	 [mapJobID]
	,[mapJobRunLogID]
	,[mapDirectionFlag]
	,[mapSystemID]
	,[mapClientID]
	,[mapRecordType]
	,[mapActionCode]
	,[mapErrorCode]

	,[PhoneNumberType]
	,[PhoneNumber]
	,[BeneficiaryId]
	,[EmergencyContactId]
	,[MemberId]
	,[SchoolId]
	,[ResponsiblePartyId]
)
SELECT
	 @intJobID														-- [mapJobID]
	,@intJobRunLogID												-- [mapJobRunLogID]
	,@intDirectionFlag												-- [mapDirectionFlag]
	,@intSystemID													-- [mapSystemID]
	,@intClientID													-- [mapClientID]
	,NULL															-- [mapRecordType]
	,NULL															-- [mapActionCode]
	,NULL															-- [mapErrorCode]

	,pn.[type]
	,pn.[text]
	,CASE pn.ReferenceIDTypeID WHEN 21 THEN pn.ReferenceID END
	,CASE pn.ReferenceIDTypeID WHEN 22 THEN epn.EmergencyContact_Id END
	,CASE pn.ReferenceIDTypeID WHEN 23 THEN mpn.Member_Id END
	,CASE pn.ReferenceIDTypeID WHEN 24 THEN spn.School_Id END
	,CASE pn.ReferenceIDTypeID WHEN 30 THEN rppn.ResponsibleParty_Id END
FROM iMaxPhoneNumber pn
	LEFT JOIN iMaxEmergencyContactPhoneNumbers epn		
		ON pn.mapJobID = epn.mapJobID
		AND pn.ReferenceID = epn.PhoneNumbers_Id
		AND pn.ReferenceIDTypeID = 22
	LEFT JOIN iMaxMemberPhoneNumbers mpn
		ON pn.mapJobID = mpn.mapJobID
		AND pn.ReferenceID = mpn.PhoneNumbers_Id
		AND pn.ReferenceIDTypeID = 23
	LEFT JOIN iMaxSchoolPhoneNumbers spn
		ON pn.mapJobID = spn.mapJobID
		AND pn.ReferenceID = spn.PhoneNumbers_Id
		AND pn.ReferenceIDTypeID = 24
	LEFT JOIN iMaxResponsiblePartyPhoneNumbers rppn
		ON pn.mapJobID = rppn.mapJobID
		AND pn.ReferenceID = rppn.PhoneNumbers_Id
		AND pn.ReferenceIDTypeID = 30
WHERE pn.mapJobID = @intX01JobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

END TRY
BEGIN CATCH

	--Get the SP Name
	SELECT @varSPName = OBJECT_NAME(@@PROCID)
	
	-- Store the Error Message in the var
	SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)
	
	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	RAISERROR(@varMessage, 16, 1)

END CATCH;

go
dba.stagetodbo
go
