Create Procedure stage.sp_TCS_JobLogic_NOYOV2 (
	@intClientID as int,
	@intJobID as int,
	@intSystemID as int,
	@intJobRunLogID as int,
	@intTestMode as int,
	@intAuditMode as int,
	@intTrackChanges as int)

As Begin

	/******************************************************************
	Purpose : This Proc will run job-specific logic for the Record8 for NOYO


	Inputs : ClientID
	JobID:	7530
	TestMode
	AuditMode
	TrackChanges

	Returns : None

	Authors : Huse 4/26/2021

	History : 
			
	Notes :

	*******************************************************************/

	Declare @intError int
	Declare @varMessage varchar(255)
	Declare @varSPName varchar(50)

	Declare @varStoredProc varchar(200)
	Declare @varLogMsg varchar(500)
	Declare @vcRegValue varchar(255)
	Declare @dteRunDate datetime
	declare @OrganizationEnterpriseID varchar(255)
	declare @ErrorJobID int

	/*
	Declare @intClientID int
	Declare @intJobID int
	Declare @intJobRunLogID int
	Declare @intTestMode int
	Declare @intAuditMode int
	Declare @intTrackChanges int

	SET @intClientID = 22129
	SET @intJobID = 5250
	SET @intJobRunLogID = -1
	SET @intTestMode = 1
	SET @intAuditMode = 0
	SET @intTrackChanges = 0
	*/
	
	Set @varStoredProc = object_name(@@procid)

	Begin Try
	
	/******************************************************************            
	  Set Organization Enterprise ID           
	*******************************************************************/            
	SET @varLogMsg = 'Set Organization Enterprise ID'            
            
	EXEC sp_mapGetDBRegValue @intClientID, @intJobID, 'OrganizationEnterpriseID', @vcRegValue OUTPUT            
            
	IF (@vcRegValue IS NULL)            
		BEGIN            
			SET @OrganizationEnterpriseID = null          
		END            
	ELSE            
		BEGIN            
			SET @OrganizationEnterpriseID = @vcRegValue
		END            
        
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg      
	
	/******************************************************************            
	  Set Error Job ID           
	*******************************************************************/            
	SET @varLogMsg = 'Set Error Job ID'            
            
	EXEC sp_mapGetDBRegValue @intClientID, @intJobID, 'ErrorJobID', @vcRegValue OUTPUT            
            
	IF (@vcRegValue IS NULL)            
		BEGIN            
			SET @ErrorJobID = 8095          
		END            
	ELSE            
		BEGIN            
			SET @ErrorJobID = convert(int,@vcRegValue)
		END            
        
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg      
	

create table #GroupDivisions
(
	GroupDivision_ID varchar(255),
	AgreementIdentifier varchar(255),
	AgreementEffectiveDate datetime,
	AgreementTerminationDate datetime,
	SitusStateCode varchar(255),
	ClientLegalName varchar(255),
	SourceSystemLabel varchar(255)
)

create table #GroupDivisionCoverages
(
	GroupDivision_ID varchar(255),
	DivisionCoverageID varchar(255),
	divisionDisplayIdentifier varchar(255),
	divisionIdentifier varchar(255),
	divisionClassCode varchar(255),
	fullName varchar(255),
	divisionStatusCode varchar(255),
	divisionStatus varchar(255),
	terminationReason varchar(255),
	terminationReasonCode varchar(255),
	divisionReinstatementDate datetime,
	paidToDate datetime,
	insuringEntityCode varchar(255),
	insuringEntity varchar(255),
	divisionEffectiveDate datetime,
	divisionTerminationDate datetime
)


create table #GroupDivisionCoveragePostalAddresses
(
	GroupDivision_ID varchar(255),
	DivisionCoverageID varchar(255),
	PostalAddressID varchar(255),
	addressUsageType varchar(255),
	addressLineOne varchar(255),
	addressLineTwo varchar(255),
	addressLineThree varchar(255),
	city varchar(255),
	region varchar(255),
	postalCode varchar(255),
	country varchar(255)
)

create table #GroupDivisionCoverageCoverages
(
	GroupDivision_ID varchar(255),
	DivisionCoverageID varchar(255),
	CoverageID varchar(255)
)


create table #GroupDivisionCoverageCoveragesEligibilityClass
(
	GroupDivision_ID varchar(255),
	DivisionCoverageID varchar(255),
	CoverageID varchar(255),
	EligibilityClassID varchar(255),
	eligibilityClassCode varchar(255),
	eligibilityClassName varchar(255),
	eligibilityDescription varchar(255),
	eligibilityClassEffectiveDate datetime,
	eligibilityClassTerminationDate datetime,
	planEffectiveDate datetime,
	planTerminationDate datetime
)


create table #GroupDivisionCoverageCoveragesPlanProductCoverage
(
	GroupDivision_ID varchar(255),
	DivisionCoverageID varchar(255),
	CoverageID varchar(255),
	PlanProductCoverageID varchar(255),
	productEffectiveDate datetime,
	productTerminationDate datetime,
	agreementGoverningJurisdiction varchar(255),
	coverageEffectiveDate datetime,
	coverageTerminationDate datetime,
	insuredTypeCode varchar(255),
	firstCoverageCode varchar(255),
	secondCoverageCode varchar(255),
	choiceCode varchar(255),
	automaticIndicator varchar(255)
)


create table #GroupDivisionCoverageCoveragesPlanProductCoverageProduct
(
	GroupDivision_ID varchar(255),
	DivisionCoverageID varchar(255),
	CoverageID varchar(255),
	PlanProductCoverageID varchar(255),
	productGroupName varchar(255),
	productName varchar(255),
	productMarketingName varchar(255),
	packageIdentifier varchar(255),
	productIdentifier varchar(255),
	sourceContractIdentifier varchar(255),
	sourcePlanIdentifier varchar(255)
)

create table #GroupAgreements
(
	GroupAgreement_ID varchar(255),
	clientLegalName varchar(255)
)


create table #GroupAgreementsAgreement
(
	GroupAgreement_ID varchar(255),
	Agreement_ID varchar(255),
	agreementIdentifier varchar(255),
	agreementStatus varchar(255),
	agreementEffectiveDate datetime,
	agreementTerminationDate datetime,
	terminationReasonCode varchar(255),
	terminationReason varchar(255),
	situsStateCode varchar(255),
	agreementReinstatementDate datetime,
	agreementAnniversary datetime,
	sourceSystemLabel varchar(255)
)

create table #GroupAgreementsProducts
(
	GroupAgreement_ID varchar(255),
	ProductsID varchar(255),
	productEffectiveDate datetime,
	productTerminationDate datetime,
	agreementGoverningJurisdiction varchar(255)
)

create table #GroupAgreementsProductsProduct
(
	GroupAgreement_ID varchar(255),
	ProductsID varchar(255),
	ProductID varchar(255),
	productGroupName varchar(255),
	productName varchar(255),
	productMarketingName varchar(255),
	productIdentifier varchar(255),
	packageIdentifier varchar(255),
	sourceContractIdentifier varchar(255),
	sourcePlanIdentifier varchar(255)
)

create table #GroupAgreementsEligiblityClass
(
	GroupAgreement_ID varchar(255),
	EligibilityClassID varchar(255),
	eligibilityClassCode varchar(255),
	eligibilityClassName varchar(255),
	eligibilityClassEffectiveDate datetime,
	eligibilityClassTerminationDate datetime,
	eligibilityDescription varchar(255),
	planEffectiveDate datetime,
	planTerminationDate datetime

)

create table #GroupAgreementsEligibilityClassProducts
(
	GroupAgreement_ID varchar(255),
	EligibilityClassID varchar(255),
	ProductsID varchar(255),
	productEffectiveDate datetime,
	productTerminationDate datetime,
	agreementGoverningJurisdiction varchar(255)
)


create table #GroupAgreementsEligibilityClassProductsProduct
(
	GroupAgreement_ID varchar(255),
	EligibilityClassID varchar(255),
	ProductsID varchar(255),
	ProductID varchar(255),
	productGroupName varchar(255),
	productName varchar(255),
	productMarketingName varchar(255),
	packageIdentifier varchar(255),
	productIdentifier varchar(255),
	sourceContractIdentifier varchar(255),
	sourcePlanIdentifier varchar(255)
)

create table #GroupAgreementsEligibilityClassProductCoverages
(
	GroupAgreement_ID varchar(255),
	EligibilityClassID varchar(255),
	ProductsID varchar(255),
	CoveragesID varchar(255),
	insuredTypeCode varchar(255),
	firstCoverageCode varchar(255),
	secondCoverageCode varchar(255),
	choiceCode varchar(255),
	coverageEffectiveDate datetime,
	coverageTerminationDate datetime,
	spouseTobaccoStatus varchar(255)
)

create table #GroupAgreementsEligibilityClassProductsProvisions
(
	GroupAgreement_ID varchar(255),
	EligibilityClassID varchar(255),
	ProductsID varchar(255),
	ProvisionsID varchar(255),
	planOptionTypeName varchar(255),
	planOptionCode varchar(255),
	provisionIdentifier varchar(255),
	provisionName varchar(255),
	provisionShortDescription varchar(255),
	provisionMediumDescription varchar(255),
	provisionFriendlyDescription varchar(255),
	provisionValueIdentifier varchar(255),
	provisionValue varchar(255),
	provisionValueShortDescription varchar(255),
	provisionValueFriendlyDescription varchar(255),
	provisionEffectiveDate datetime,
	provisionTerminationDate datetime,
	provisionDerived varchar(255),
	provisionIsIncludedPlanSummary varchar(255),
	choiceCode varchar(255),
	provisionValueQuantity varchar(255),
	provisionValueUnitTypeCode varchar(255)
)

create table #Member
(
	MemberID varchar(255),
	clientEnterpriseIdentifier varchar(255),
	dateOfHire datetime,
	terminationReason varchar(255)
)



create table #MemberSummary
(
	MemberID varchar(255),
	MemberSummaryID varchar(255),
	personEnterpriseIdentifier varchar(255),
	memberStatus varchar(255),
	memberType varchar(255),
	terminationDate datetime
)


create table #CoveragePremium
(
	MemberID varchar(255),
	MemberSummaryID varchar(255),
	CoveragePremiumID varchar(255),
	totalPremium varchar(255)
)


create table #MemberPerson
(
	MemberID varchar(255),
	PersonID varchar(255),
	enterpriseIdentifier varchar(255),
	socialSecurityNumber varchar(255),
	socialSecurityNumberHash varchar(255),
	dateOfBirth datetime,
	gender varchar(255)
)

create table #MemberPersonName
(
	MemberID varchar(255),
	PersonID varchar(255),
	PersonNameID varchar(255),
	firstName varchar(255),
	middleNames varchar(255),
	lastName varchar(255)
)

create table #MemberPersonPostalAddresses
(
	MemberID varchar(255),
	PersonID varchar(255),
	PostalAddressID varchar(255),
	addressUsageType varchar(255),
	addressLineOne varchar(255),
	addressLineTwo varchar(255),
	addressLineThree varchar(255),
	city varchar(255),
	region varchar(255),
	postalCode varchar(255),
	country varchar(255)
)

create table #MemberGroupAgreementCoverages
(
	GroupAgreementCoverageID varchar(255),
	MemberID varchar(255),
	agreementIdentifier varchar(255)
)

create table #MemberGroupAgreementSourceSystem
(
	AgreementSourceSystemID varchar(255),
	GroupAgreementCoverageID varchar(255),
	sourceSystemLabel varchar(255)
)

create table #MemberGroupAgreementDivisionCoverages
(
	DivisionCoverageID varchar(255),
	GroupAgreementCoverageID varchar(255),
	divisionDisplayIdentifier varchar(255),
	divisionClassCode varchar(255)

)

create table #MemberGroupAgreementDivisionCoveragesCoverages
(
	CoverageID varchar(255),
	DivisionCoverageID varchar(255),
	effectiveDate datetime,
	terminationDate datetime,
	volumeAmount varchar(255)
)

create table #MemberGroupAgreementDivisionCoveragesCoveragesCoveragePremium
(
	CoveragePremiumID varchar(255),
	CoverageID varchar(255),
	totalPremium varchar(255)
)

create table #MemberGroupAgreementDivisionCoveragesCoveragesEligibilityClass
(
	EligibilityClassID varchar(255),
	CoverageID varchar(255),
	eligibilityClassCode varchar(255),
	eligibilityClassName varchar(255)

)

create table #MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverage
(
	PlanProductCoverageID varchar(255),
	CoverageID varchar(255),
	insuredTypeCode varchar(255),
	firstCoverageCode varchar(255),
	secondCoverageCode varchar(255),
	choiceCode varchar(255),
	automaticIndicator bit

)

create table #MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverageDependents
(
	PlanProductCoverageDependentID varchar(255),
	PlanProductCoverageID varchar(255),
	indexField varchar(255)
)

create table #MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverageProduct
(
	ProductID varchar(255),
	PlanProductCoverageID varchar(255),
	productGroupName varchar(255),
	productMarketingName varchar(255),
	packageIdentifier varchar(255),
	productIdentifier varchar(255)

)

create table #MemberDependent
(
	DependentID varchar(255),
	MemberID varchar(255),
	indexField int,
	relationshipToMember varchar(255),
	dateOfBirth datetime,
	gender varchar(255),
	terminationDate datetime
)

create table #MemberDependentPersonName
(
	MemberID varchar(255),
	PersonNameID varchar(255),
	DependentID varchar(255),
	firstName varchar(255),
	middleNames varchar(255),
	lastName varchar(255)
)

create table #MemberEarnings
(
	MemberID varchar(255),
	EarningsID varchar(255),
	earningsDefinition varchar(255),
	salary varchar(255),
	salaryMode varchar(255)
)

create table #MemberPayrollFrequencySourceSystem
(
	MemberID varchar(255),
	EarningsID varchar(255),
	PayrollFrequencySourceSystemID varchar(255),
	sourceSystemLabel varchar(255)
)


create table #MemberRecordMetadata
(
	MemberID varchar(255),
	RecordMetadataID varchar(255),
	recordCreatedDate datetime,
	recordUpdatedDate datetime,
	recordCreatedByIdentifier varchar(255),
	recordUpdatedByIdentifier varchar(255)
)

create table #GroupMembers
(
	GroupMemberID int identity(1,1),
	GroupDivision_ID varchar(255),
	MemberID varchar(255),
	agreementIdentifier varchar(255)
)

create table #MemberDependentCoverageWithIdentity
(
	DependentCoverageID int identity(100000,1),
	GroupDivisionID varchar(255),
	GroupMemberDependentID varchar(255),
	productName varchar(255),
	firstCoverageCode varchar(255),
	secondCoverageCode varchar(255),
	choiceCode varchar(255),
	coverageEffectiveDate datetime,
	terminationDate datetime,
	volumeAmount varchar(255)
)


create table #PlanProductCoverageIDs
(
	IdentityID int identity(1,1),
	RowNumber int,
	DivisionCoverageID varchar(255),
	PlanProductCoverageID varchar(255),
	productName varchar(255)
)


create table #Enrollments
(
	EnrollmentsID int identity(-1000,1),
	PlanProductCoverageIdentityID int,
	PlanProductCoverageID varchar(255),
	DivisionCoverageID varchar(255),
	GroupDivision_ID varchar(255),
	divisionIdentifier varchar(255),
	divisionClassCode varchar(255),
	eligibilityClassCode varchar(255),
	eligibilityClassName varchar(255),
	productName varchar(255),
	productGroupName varchar(255),
	coverageEffectiveDate varchar(255),
	coverageTerminationDate varchar(255),
	divisionEffectiveDate varchar(255),
	divisionTerminationDate varchar(255),
	agreementIdentifier varchar(255),
	packageIdentifier varchar(255),
	productIdentifier varchar(255)
)

create table #Plans
(
	PlanProductCoverageID varchar(255),
	DivisionCoverageID varchar(255),
	secondCoverageCode varchar(255),
	productName varchar(255),
	productGroupName varchar(255),
	firstCoverageCode varchar(255),
	choiceCode varchar(255),
	productEffectiveDate varchar(255),
	productTerminationDate varchar(255),
	insuredTypeCode varchar(255)
)


create table #GroupMemberDependent
(
	GroupMemberDependentID int identity(1000,1),
	GroupMemberID int,
	MemberID varchar(255),
	DependentID varchar(255),
	indexField varchar(255),
	relationshipToMember varchar(255),
	dateOfBirth datetime,
	gender varchar(255),
	terminationDate datetime
)


create table #MemberSearchMember
(
	MemberID varchar(255),
	personEnterpriseIdentifier varchar(255),
	personDisplayName varchar(255),
	dateOfBirth datetime,
	clientEmployeeIdentifierType varchar(255),
	clientEmployeeIdentifier varchar(255),
	socialSecurityNumber varchar(255),
	memberStatus varchar(255),
	memberType varchar(255),
	terminationDate varchar(255)
)

create table #MemberSearchMemberEarnings
(
	earningsID varchar(255),
	MemberID varchar(255),
	salaryMode varchar(255),
	salary varchar(255),
	weeklyWorkHours varchar(255)
)

create table #OpenEnrollment
(
	openEnrollmentID varchar(255),
	policy varchar(255),
	packageIdentifier varchar(255),
	productIdentifier varchar(255),
	userIdentifier varchar(255),
	effectiveDate datetime,
	beginDate datetime,
	endDate datetime
)


insert into #GroupDivisions
select div4127.Field1 as GroupDivision_ID,
	div4127.Field2 as AgreementIdentifier,
	convert(datetime,div4127.Field3) as AgreementEffectiveDate,
	convert(datetime,div4127.Field4) as AgreementTerminationDate,
	div4127.Field5 as SitusStateCode,
	div4127.Field6 as ClientLegalName,
	div4128.Field11 as SourceSystemLabel
from DataIOGeneric_API1 div4127
	inner join DataIOGeneric_API1 div4128
		on div4127.mapjobid = div4128.mapjobid
			and div4127.field7 = div4128.field10
			and div4128.maprecordtype = 'ass'
where div4127.mapjobid = @intjobid
and div4127.maprecordtype = 'gd'

create index ix_GroupDivisions_GroupDivision_ID on #GroupDivisions (GroupDivision_ID)

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, 'Loaded #GroupDivisions'      


insert into #GroupDivisionCoverages
select div4127.GroupDivision_ID,
	div4129.Field12 as DivisionCoverageID,
	div4129.Field14 as divisionDisplayIdentifier,
	div4129.Field15 as divisionIdentifier,
	div4129.Field16 as divisionClassCode,
	div4129.Field17 as fullName,
	div4129.Field18 as divisionStatusCode,
	div4129.Field19 as divisionStatus,
	div4129.Field20 as terminationReason,
	div4129.Field21 as terminationReasonCode,
	case
		when ltrim(rtrim(div4129.Field22)) != ''
			then convert(datetime,div4129.Field22)
	end as divisionReinstatementDate,
	convert(datetime,
		case 
			when div4129.Field24 like '000%' or div4129.Field24 like '%9999'
				then null
			else
				div4129.Field24
		end) as paidToDate,
	div4129.Field25 as insuringEntityCode,
	div4129.Field26 as insuringEntity,
	convert(datetime,div4129.Field27) as divisionEffectiveDate,
	convert(datetime,div4129.Field28) as divisionTerminationDate
from #GroupDivisions div4127
	inner join DataIOGeneric_API1 div4129
		on div4129.mapjobid = @intjobid
			and div4127.GroupDivision_ID = div4129.Field13
			and div4129.maprecordtype = 'dc'

update #GroupDivisionCoverages
set divisionTerminationDate = null
where divisionTerminationDate = '99991231'

create index ix_GroupDivisionCoverages_DivisionCoverageID on #GroupDivisionCoverages (DivisionCoverageID)
create index ix_GroupDivisionCoverages_GroupDivision_ID on #GroupDivisionCoverages (GroupDivision_ID)

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, 'Loaded #GroupDivisionCoverages'      


insert into #GroupDivisionCoveragePostalAddresses
select div4127.GroupDivision_ID,
	div4129.DivisionCoverageID,
	div4130.Field30 as PostalAddressID,
	div4130.Field32 as addressUsageType,
	div4130.Field33 as addressLineOne,
	div4130.Field34 as addressLineTwo,
	div4130.Field35 as addressLineThree,
	div4130.Field36 as city,
	div4130.Field37 as region,
	div4130.Field38 as postalCode,
	div4130.Field39 as country
from #GroupDivisions div4127
	inner join #GroupDivisionCoverages div4129
		on div4127.GroupDivision_ID = div4129.GroupDivision_ID
	inner join DataIOGeneric_API1 div4130
		on div4130.mapjobid = @intjobid
			and div4129.DivisionCoverageID = div4130.Field31
			and div4130.maprecordtype = 'pa'

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, 'Loaded #GroupDivisionCoveragePostalAddresses'      

insert into #GroupDivisionCoverageCoverages
select div4127.GroupDivision_ID,
	div4129.DivisionCoverageID,
	div4131.Field40 as CoverageID
from #GroupDivisions div4127
	inner join #GroupDivisionCoverages div4129
		on div4127.GroupDivision_ID = div4129.GroupDivision_ID
	inner join DataIOGeneric_API1 div4131
		on div4131.mapjobid = @intjobid
			and div4129.DivisionCoverageID = div4131.Field41
			and div4131.maprecordtype = 'C'

create index ix_GroupDivisionCoverageCoverages_CoverageID on #GroupDivisionCoverageCoverages (CoverageID)
create index ix_GroupDivisionCoverageCoverages_DivisionCoverageID on #GroupDivisionCoverageCoverages (DivisionCoverageID)

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, 'Loaded #GroupDivisionCoverageCoverages'      


insert into #GroupDivisionCoverageCoveragesEligibilityClass
select div4127.GroupDivision_ID,
	div4129.DivisionCoverageID,
	div4131.CoverageID,
	div4132.Field44 as EligibilityClassID,
	div4132.Field46 as eligibilityClassCode,
	div4132.Field47 as eligibilityClassName,
	div4132.Field48 as eligibilityDescription,
	convert(datetime,div4132.Field49) as eligibilityClassEffectiveDate,
	convert(datetime,div4132.Field50) as eligibilityClassTerminationDate,
	convert(datetime,div4132.Field51) as planEffectiveDate,
	convert(datetime,div4132.Field52) as planTerminationDate
from #GroupDivisions div4127
	inner join #GroupDivisionCoverages div4129
		on div4127.GroupDivision_ID = div4129.GroupDivision_ID
	inner join #GroupDivisionCoverageCoverages div4131
		on div4129.DivisionCoverageID = div4131.DivisionCoverageID
	inner join DataIOGeneric_API1 div4132
		on div4132.mapjobid = @intjobid
			and div4131.CoverageID = div4132.Field45
			and div4132.maprecordtype = 'ec'

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, 'Loaded #GroupDivisionCoverageCoveragesEligibilityClass'      


insert into #GroupDivisionCoverageCoveragesPlanProductCoverage
select div4127.GroupDivision_ID,
	div4129.DivisionCoverageID,
	div4131.CoverageID,
	div4133.Field53 as PlanProductCoverageID,
	convert(datetime,div4133.Field56) as productEffectiveDate,
	convert(datetime,div4133.Field57) as productTerminationDate,
	div4133.Field58 as agreementGoverningJurisdiction,
	convert(datetime,div4133.Field59) as coverageEffectiveDate,
	convert(datetime,div4133.Field60) as coverageTerminationDate,
	div4133.Field61 as insuredTypeCode,
	div4133.Field62 as firstCoverageCode,
	div4133.Field63 as secondCoverageCode,
	div4133.Field64 as choiceCode,
	div4133.Field65 as automaticIndicator
from #GroupDivisions div4127
	inner join #GroupDivisionCoverages div4129
		on div4127.GroupDivision_ID = div4129.GroupDivision_ID
	inner join #GroupDivisionCoverageCoverages div4131
		on div4129.DivisionCoverageID = div4131.DivisionCoverageID
	inner join DataIOGeneric_API1 div4133
		on div4133.mapjobid = @intjobid
			and div4131.CoverageID = div4133.Field54
			and div4133.maprecordtype = 'ppc'

update #GroupDivisionCoverageCoveragesPlanProductCoverage
set insuredTypeCode = 'Employee plus Children'
where insuredTypeCode = 'Employee & Children'

update #GroupDivisionCoverageCoveragesPlanProductCoverage
set CoverageTerminationDate = null
where CoverageTerminationDate = '99991231'

create index ix_GroupDivisionCoverageCoveragesPlanProductCoverage_PlanProductCoverageID on #GroupDivisionCoverageCoveragesPlanProductCoverage (PlanProductCoverageID)
create index ix_GroupDivisionCoverageCoveragesPlanProductCoverage_DivisionCoverageID on #GroupDivisionCoverageCoveragesPlanProductCoverage (DivisionCoverageID)

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, 'Loaded #GroupDivisionCoverageCoveragesPlanProductCoverage'      

insert into #GroupDivisionCoverageCoveragesPlanProductCoverageProduct
select div4127.GroupDivision_ID,
	div4129.DivisionCoverageID as DivisionCoverageID,
	div4131.CoverageID as CoverageID,
	div4133.PlanProductCoverageID,
	div4134.Field68 as productGroupName,
	div4134.Field69 as productName,
	div4134.Field70 as productMarketingName,
	div4134.Field71 as packageIdentifier,
	div4134.Field72 as productIdentifier,
	div4134.Field73 as sourceContractIdentifier,
	div4134.Field74 as sourcePlanIdentifier
from #GroupDivisions div4127
	inner join #GroupDivisionCoverages div4129
		on div4127.GroupDivision_ID = div4129.GroupDivision_ID
	inner join #GroupDivisionCoverageCoverages div4131
		on div4129.DivisionCoverageID = div4131.DivisionCoverageID
	inner join #GroupDivisionCoverageCoveragesPlanProductCoverage div4133
		on div4131.CoverageID = div4133.CoverageID
	inner join DataIOGeneric_API1 div4134
		on div4134.mapjobid = @intjobid
			and div4133.PlanProductCoverageID = div4134.Field67
			and div4134.maprecordtype = 'prod'

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, 'Loaded #GroupDivisionCoverageCoveragesPlanProductCoverageProduct'      


insert into #GroupAgreements
select agr4136.Field1 as GroupAgreement_ID,
	agr4136.Field3 as clientLegalName
from DataIOGeneric_API2 agr4136
where agr4136.mapjobid = @intjobid
and agr4136.mapRecordType = 'ga'

create index ix_GroupAgreements_GroupAgreement_ID on #GroupAgreements (GroupAgreement_ID)

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, 'Loaded #GroupAgreements'      


insert into #GroupAgreementsAgreement
select agr4136.GroupAgreement_ID,
	agr4137.Field6 as Agreement_ID,
	agr4137.Field8 as agreementIdentifier,
	agr4137.Field9 as agreementStatus,
	convert(datetime,agr4137.Field10) as agreementEffectiveDate,
	convert(datetime,agr4137.Field11) as agreementTerminationDate,
	agr4137.Field12 as terminationReasonCode,
	agr4137.Field13 as terminationReason,
	agr4137.Field14 as situsStateCode,
	case
		when ltrim(rtrim(agr4137.Field15)) not in ( '','--')
			then convert(datetime,agr4137.Field15)
	end as agreementReinstatementDate,
	convert(datetime,agr4137.Field16) as agreementAnniversary,
	agr4138.Field20 as sourceSystemLabel
from #GroupAgreements agr4136
	inner join DataIOGeneric_API2 agr4137
		on agr4137.mapjobid = @intjobid
			and agr4136.GroupAgreement_ID = agr4137.Field7
			and agr4137.mapRecordType = 'a'
	inner join DataIOGeneric_API2 agr4138
		on agr4138.mapjobid = @intjobid
			and agr4137.Field6 = agr4138.Field19
			and agr4138.mapRecordType = 'ss'

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, 'Loaded #GroupAgreementsAgreement'      


insert into #GroupAgreementsProducts
select agr4136.GroupAgreement_ID,
	agr4139.Field21 as ProductsID,
	convert(datetime,agr4139.Field24) as productEffectiveDate,
	convert(datetime,agr4139.Field25) as productTerminationDate,
	agr4139.Field26 as agreementGoverningJurisdiction
from #GroupAgreements agr4136
	inner join DataIOGeneric_API2 agr4139
		on agr4139.mapJobID = @intjobid
			and agr4136.GroupAgreement_ID = agr4139.Field22
			and agr4139.mapRecordType = 'prods'

create index ix_GroupAgreementProducts_GroupAgreement_ID on #GroupAgreementsProducts (GroupAgreement_ID)

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, 'Loaded #GroupAgreementsProducts'      


insert into #GroupAgreementsProductsProduct
select agr4136.GroupAgreement_ID,
	agr4139.ProductsID,
	agr4140.Field27 as ProductID,
	agr4140.Field29 as productGroupName,
	agr4140.Field30 as productName,
	agr4140.Field31 as productMarketingName,
	agr4140.Field32 as productIdentifier,
	agr4140.Field33 as packageIdentifier,
	agr4140.Field34 as sourceContractIdentifier,
	agr4140.Field35 as sourcePlanIdentifier
from #GroupAgreements agr4136
	inner join #GroupAgreementsProducts agr4139
		on agr4136.GroupAgreement_ID = agr4139.GroupAgreement_ID
	inner join DataIOGeneric_API2 agr4140
		on agr4140.mapJobID = @intjobid
			and agr4139.ProductsID = agr4140.Field28
			and agr4140.mapRecordType = 'prod'

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, 'Loaded #GroupAgreementsProductsProduct'      


insert into #GroupAgreementsEligiblityClass
select agr4136.GroupAgreement_ID,
	agr4141.Field36 as EligibilityClassID,
	agr4141.Field38 as eligibilityClassCode,
	agr4141.Field39 as eligibilityClassName,
	convert(datetime,agr4141.Field40) as eligibilityClassEffectiveDate,
	convert(datetime,agr4141.Field41) as eligibilityClassTerminationDate,
	agr4141.Field42 as eligibilityDescription,
	convert(datetime,agr4141.Field43) as planEffectiveDate,
	convert(datetime,agr4141.Field44) as planTerminationDate
from #GroupAgreements agr4136
	inner join DataIOGeneric_API2 agr4141
		on agr4141.mapJobID = @intjobid
			and agr4136.GroupAgreement_ID = agr4141.Field37
			and agr4141.mapRecordType = 'ecs'

create index ix_GroupAgreementsEligibilityClass_EligibilityClassID on #GroupAgreementsEligiblityClass (EligibilityClassID)
create index ix_GroupAgreementsEligibilityClass_GroupAgreement_ID on #GroupAgreementsEligiblityClass (GroupAgreement_ID)

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, 'Loaded #GroupAgreementsEligiblityClass'      


insert into #GroupAgreementsEligibilityClassProducts
select agr4136.GroupAgreement_ID,
	agr4141.EligibilityClassID,
	agr4142.Field46 as ProductsID,
	convert(datetime,agr4142.Field49) as productEffectiveDate,
	convert(datetime,agr4142.Field50) as productTerminationDate,
	agr4142.Field51 as agreementGoverningJurisdiction
from #GroupAgreements agr4136
	inner join #GroupAgreementsEligiblityClass agr4141
		on agr4136.GroupAgreement_ID = agr4141.GroupAgreement_ID
	inner join DataIOGeneric_API2 agr4142
		on agr4142.mapJobID = @intjobid
			and agr4141.EligibilityClassID = agr4142.Field47
			and agr4142.mapRecordType = 'prods2'

create index ix_GroupAgreementsEligibilityClassProducts_EligibilityClassID on #GroupAgreementsEligibilityClassProducts (EligibilityClassID)
create index ix_GroupAgreementsEligibilityClassProducts_ProductsID on #GroupAgreementsEligibilityClassProducts (ProductsID)

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, 'Loaded #GroupAgreementsEligibilityClassProducts'      


insert into #GroupAgreementsEligibilityClassProductsProduct
select agr4136.GroupAgreement_ID,
	agr4141.EligibilityClassID,
	agr4142.ProductsID,
	agr4143.Field54 as ProductID,
	agr4143.Field56 as productGroupName,
	agr4143.Field57 as productName,
	agr4143.Field58 as productMarketingName,
	agr4143.Field59 as packageIdentifier,
	agr4143.Field60 as productIdentifier,
	agr4143.Field61 as sourceContractIdentifier,
	agr4143.Field62 as sourcePlanIdentifier
from #GroupAgreements agr4136
	inner join #GroupAgreementsEligiblityClass agr4141
		on agr4136.GroupAgreement_ID = agr4141.GroupAgreement_ID
	inner join #GroupAgreementsEligibilityClassProducts agr4142
		on agr4141.EligibilityClassID = agr4142.EligibilityClassID
	inner join DataIOGeneric_API2 agr4143
		on agr4143.mapJobID = @intjobid
			and agr4142.ProductsID = agr4143.Field55
			and agr4143.mapRecordType = 'PROD2'

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, 'Loaded #GroupAgreementsEligibilityClassProductsProduct'      


insert into #GroupAgreementsEligibilityClassProductCoverages
select agr4136.GroupAgreement_ID,
	agr4141.EligibilityClassID,
	agr4142.ProductsID,
	agr4144.Field63 as CoveragesID,
	agr4144.Field65 as insuredTypeCode,
	agr4144.Field66 as firstCoverageCode,
	agr4144.Field67 as secondCoverageCode,
	agr4144.Field68 as choiceCode,
	convert(datetime,agr4144.Field69) as coverageEffectiveDate,
	convert(datetime,agr4144.Field70) as coverageTerminationDate,
	agr4145.Field74 as spouseTobaccoStatus
from #GroupAgreements agr4136
	inner join #GroupAgreementsEligiblityClass agr4141
		on agr4136.GroupAgreement_ID = agr4141.GroupAgreement_ID
	inner join #GroupAgreementsEligibilityClassProducts agr4142
		on agr4141.EligibilityClassID = agr4142.EligibilityClassID
	inner join DataIOGeneric_API2 agr4144
		on agr4144.mapJobID = @intjobid
			and agr4142.ProductsID = agr4144.Field64
			and agr4144.mapRecordType = 'c'
	inner join DataIOGeneric_API2 agr4145
		on agr4145.mapJobID = @intjobid
			and agr4144.Field63 = agr4145.Field73
			and agr4145.mapRecordType = 'BO'

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, 'Loaded #GroupAgreementsEligibilityClassProductCoverages'      


insert into #GroupAgreementsEligibilityClassProductsProvisions
select agr4136.GroupAgreement_ID,
	agr4141.EligibilityClassID,
	agr4142.ProductsID,
	agr4146.Field75 as ProvisionsID,
	agr4146.Field77 as planOptionTypeName,
	agr4146.Field78 as planOptionCode,
	agr4146.Field79 as provisionIdentifier,
	agr4146.Field80 as provisionName,
	agr4146.Field81 as provisionShortDescription,
	agr4146.Field82 as provisionMediumDescription,
	agr4146.Field83 as provisionFriendlyDescription,
	agr4146.Field84 as provisionValueIdentifier,
	agr4146.Field85 as provisionValue,
	agr4146.Field86 as provisionValueShortDescription,
	agr4146.Field87 as provisionValueFriendlyDescription,
	convert(datetime,agr4146.Field88) as provisionEffectiveDate,
	convert(datetime,agr4146.Field89) as provisionTerminationDate,
	agr4146.Field90 as provisionDerived,
	agr4146.Field91 as provisionIsIncludedPlanSummary,
	agr4146.Field92 as choiceCode,
	agr4146.Field93 as provisionValueQuantity,
	agr4146.Field94 as provisionValueUnitTypeCode
from #GroupAgreements agr4136
	inner join #GroupAgreementsEligiblityClass agr4141
		on agr4136.GroupAgreement_ID = agr4141.GroupAgreement_ID
	inner join #GroupAgreementsEligibilityClassProducts agr4142
		on agr4141.EligibilityClassID = agr4142.EligibilityClassID
	inner join DataIOGeneric_API2 agr4146
		on agr4146.mapJobID = @intjobid
			and agr4142.ProductsID = agr4146.Field76
			and agr4146.mapRecordType = 'prov'

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, 'Loaded #GroupAgreementsEligibilityClassProductsProvisions'      


insert into #Member
select mem4148.Field1 as MemberID,
	mem4148.Field4 as clientEnterpriseIdentifier,
	mem4148.Field5 as dateOfHire,
	mem4148.Field9 as terminationReason
from DataIOGeneric_API3 mem4148
where mapjobid = @intjobid
and maprecordtype = 'm'

create index ix_Member_MemberID on #Member (MemberID)

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, 'Loaded #Member'      


insert into #MemberSummary
select mem4148.MemberID,
	mem4149.Field10 as MemberSummaryID,
	mem4149.Field13 as personEnterpriseIdentifier,
	mem4149.Field14 as memberStatus,
	mem4149.Field16 as memberType,
	convert(datetime,mem4149.Field17) as terminationDate
from #Member mem4148
	inner join DataIOGeneric_API3 mem4149
		on mem4149.mapjobid = @intjobid
			and mem4148.MemberID = mem4149.Field12
			and mem4149.maprecordtype = 'ms'

update #MemberSummary
set terminationDate = null
where terminationDate = '99991231'

create index ix_MemberSummary_MemberID on #MemberSummary (MemberID)

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, 'Loaded #MemberSummary'      


insert into #CoveragePremium
select mem4148.MemberID,
	mem4149.MemberSummaryID,
	mem4150.Field19 as CoveragePremiumID,
	mem4150.Field21 as totalPremium
from #Member mem4148
	inner join #MemberSummary mem4149
		on mem4148.MemberID = mem4149.MemberID
	inner join DataIOGeneric_API3 mem4150
		on mem4150.mapjobid = @intjobid
			and mem4149.MemberSummaryID = mem4150.Field20
			and mem4150.maprecordtype = 'cp'

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, 'Loaded #CoveragePremium'      


insert into #MemberPerson
select mem4148.MemberID,
	mem4152.Field25 as PersonID,
	mem4152.Field27 as enterpriseIdentifier,
	replace(mem4152.Field30,'-','') as socialSecurityNumber,
	mem4152.Field31 as socialSecurityNumberHash,
	convert(datetime,mem4152.Field32) as dateOfBirth,
	left(ltrim(rtrim(mem4152.Field34)),1) as gender
from #Member mem4148
	inner join DataIOGeneric_API3 mem4152
		on mem4152.mapJobID = @intjobid
			and mem4148.MemberID = mem4152.Field26
			and mem4152.mapRecordType = 'p'

create index ix_MemberPerson_MemberID on #MemberPerson (MemberID)

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, 'Loaded #MemberPerson'      


insert into #MemberPersonName
select mem4148.MemberID,
	mem4152.PersonID,
	mem4153.Field35 as PersonNameID,
	mem4153.Field37 as firstName,
	mem4153.Field38 as middleNames,
	mem4153.Field39 as lastName
from #Member mem4148
	inner join #MemberPerson mem4152
		on mem4148.MemberID = mem4152.MemberID
	inner join DataIOGeneric_API3 mem4153
		on mem4153.mapjobid = @intjobid
			and mem4152.PersonID = mem4153.Field36
			and mem4153.maprecordtype = 'pn'

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, 'Loaded #MemberPersonName'      


insert into #MemberPersonPostalAddresses
select mem4148.MemberID,
	mem4152.PersonID,
	mem4181.Field100 as PostalAddressID,
	mem4181.Field102 as addressUsageType,
	mem4181.Field103 as addressLineOne,
	mem4181.Field104 as addressLineTwo,
	mem4181.Field105 as addressLineThree,
	mem4181.Field106 as city,
	mem4181.Field107 as region,
	mem4181.Field108 as postalCode,
	mem4181.Field109 as country
from #Member mem4148
	inner join #MemberPerson mem4152
		on mem4148.MemberID = mem4152.MemberID
	inner join DataIOGeneric_API3 mem4181
		on mem4181.mapjobid = @intjobid
			and mem4152.PersonID = mem4181.Field101
			and mem4181.maprecordtype = 'mpa'

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, 'Loaded #MemberPersonPostalAddresses'      


insert into #MemberGroupAgreementCoverages
select mem4183.Field113 as GroupAgreementCoverageID,
	mem4148.MemberID,
	mem4183.Field115 as agreementIdentifier
from #Member mem4148
	inner join DataIOGeneric_API3 mem4183
		on mem4183.mapjobid = @intjobid
			and mem4148.MemberID = mem4183.Field114
			and mem4183.maprecordtype = 'gac'

create index ix_MemberGroupAgreementCoverages_GroupAgreementCoverageID on #MemberGroupAgreementCoverages (GroupAgreementCoverageID)

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, 'Loaded #MemberGroupAgreementCoverages'      


insert into #MemberGroupAgreementSourceSystem
select mem4184.Field118 as AgreementSourceSystemID,
	mem4183.GroupAgreementCoverageID,
	mem4184.Field120 as sourceSystemLabel
from #MemberGroupAgreementCoverages mem4183
	inner join DataIOGeneric_API3 mem4184
		on mem4184.mapjobid = @intjobid
			and mem4183.GroupAgreementCoverageID = mem4184.Field119
			and mem4184.maprecordtype = 'mass'
	
	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, 'Loaded #MemberGroupAgreementSourceSystem'      


insert into #MemberGroupAgreementDivisionCoverages
select mem4185.Field121 as DivisionCoverageID,
	mem4183.GroupAgreementCoverageID,
	mem4185.Field123 as divisionDisplayIdentifier,
	mem4185.Field124 as divisionClassCode
from #MemberGroupAgreementCoverages mem4183
	inner join DataIOGeneric_API3 mem4185
		on mem4185.mapjobid = @intjobid
			and mem4183.GroupAgreementCoverageID = mem4185.Field122
			and mem4185.maprecordtype = 'mdc'

create index ix_MemberGroupAgreementDivisionCoverages_GroupAgreementCoverageID on #MemberGroupAgreementDivisionCoverages (GroupAgreementCoverageID)

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, 'Loaded #MemberGroupAgreementDivisionCoverages'      


insert into #MemberGroupAgreementDivisionCoveragesCoverages
select mem4186.Field126 as CoverageID,
	mem4185.DivisionCoverageID,
	convert(datetime,mem4186.Field130) as effectiveDate,
	convert(datetime,mem4186.Field131) as terminationDate,
	mem4186.Field133 as volumeAmount
from #MemberGroupAgreementCoverages mem4183
	inner join #MemberGroupAgreementDivisionCoverages mem4185
		on mem4183.GroupAgreementCoverageID = mem4185.GroupAgreementCoverageID
	inner join DataIOGeneric_API3 mem4186
		on mem4186.mapjobid = @intjobid
			and mem4185.DivisionCoverageID = mem4186.Field127
			and mem4186.maprecordtype = 'gadcc'

update #MemberGroupAgreementDivisionCoveragesCoverages
set terminationDate = null
where terminationDate = '99991231'

create index ix_MemberGroupAgreementDivisionCoveragesCoverages_DivisionCoverageID on #MemberGroupAgreementDivisionCoveragesCoverages (DivisionCoverageID)

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, 'Loaded #MemberGroupAgreementDivisionCoveragesCoverages'      


insert into #MemberGroupAgreementDivisionCoveragesCoveragesEligibilityClass
select mem4160.Field67 as EligibilityClassID,
	mem4186.CoverageID,
	mem4160.Field69 as eligibilityClassCode,
	mem4160.Field70 as eligibilityClassName
from #MemberGroupAgreementCoverages mem4183
	inner join #MemberGroupAgreementDivisionCoverages mem4185
		on mem4183.GroupAgreementCoverageID = mem4185.GroupAgreementCoverageID
	inner join #MemberGroupAgreementDivisionCoveragesCoverages mem4186
		on mem4185.DivisionCoverageID = mem4186.DivisionCoverageID
	inner join DataIOGeneric_API3 mem4160
		on mem4160.mapjobid = @intjobid
			and mem4186.CoverageID = mem4160.Field68
			and mem4160.maprecordtype = 'ec2'

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, 'Loaded #MemberGroupAgreementDivisionCoveragesCoveragesEligibilityClass'      


insert into #MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverage
select mem4158.Field52 as PlanProductCoverageID,
	mem4186.CoverageID,
	mem4158.Field55 as insuredTypeCode,
	mem4158.Field56 as firstCoverageCode,
	mem4158.Field57 as secondCoverageCode,
	mem4158.Field58 as choiceCode,
	convert(bit,mem4158.Field59) as automaticIndicator
from #MemberGroupAgreementCoverages mem4183
	inner join #MemberGroupAgreementDivisionCoverages mem4185
		on mem4183.GroupAgreementCoverageID = mem4185.GroupAgreementCoverageID
	inner join #MemberGroupAgreementDivisionCoveragesCoverages mem4186
		on mem4185.DivisionCoverageID = mem4186.DivisionCoverageID
	inner join DataIOGeneric_API3 mem4158
		on mem4158.mapjobid = @intjobid
			and mem4186.CoverageID = mem4158.Field53
			and mem4158.maprecordtype = 'ppc2'

create index ix_MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverage_CoverageID on #MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverage (CoverageID)

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, 'Loaded #MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverage'      


insert into #MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverageDependents
select mem4189.Field134 as PlanProductCoverageDependentID,
	mem4158.PlanProductCoverageID,
	mem4189.Field136 as indexField 
from #MemberGroupAgreementCoverages mem4183
	inner join #MemberGroupAgreementDivisionCoverages mem4185
		on mem4183.GroupAgreementCoverageID = mem4185.GroupAgreementCoverageID
	inner join #MemberGroupAgreementDivisionCoveragesCoverages mem4186
		on mem4185.DivisionCoverageID = mem4186.DivisionCoverageID
	inner join #MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverage mem4158
		on mem4186.CoverageID = mem4158.CoverageID
	inner join DataIOGeneric_API3 mem4189
		on mem4189.mapjobid = @intjobid
			and mem4158.PlanProductCoverageID = mem4189.Field135
			and mem4189.maprecordtype = 'ppcd'

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, 'Loaded #MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverageDependents'      


insert into #MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverageProduct
select mem4159.Field61 as ProductID,
	mem4157.PlanProductCoverageID,
	mem4159.Field63 as productGroupName,
	mem4159.Field64 as productMarketingName,
	mem4159.Field65 as packageIdentifier,
	mem4159.Field66 as productIdentifier
from #MemberGroupAgreementCoverages mem4183
	inner join #MemberGroupAgreementDivisionCoverages mem4185
		on mem4183.GroupAgreementCoverageID = mem4185.GroupAgreementCoverageID
	inner join #MemberGroupAgreementDivisionCoveragesCoverages mem4186
		on mem4185.DivisionCoverageID = mem4186.DivisionCoverageID
	inner join #MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverage mem4157
		on mem4186.CoverageID = mem4157.CoverageID
	inner join DataIOGeneric_API3 mem4159
		on mem4159.mapjobid = @intjobid
			and mem4157.PlanProductCoverageID = mem4159.Field62
			and mem4159.maprecordtype = 'prod3'

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, 'Loaded #MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverageProduct'      


insert into #MemberGroupAgreementDivisionCoveragesCoveragesCoveragePremium
select mem4157.Field49 as CoveragePremiumID,
	mem4186.CoverageID,
	mem4157.Field51 as totalPremium
from #MemberGroupAgreementCoverages mem4183
	inner join #MemberGroupAgreementDivisionCoverages mem4185
		on mem4183.GroupAgreementCoverageID = mem4185.GroupAgreementCoverageID
	inner join #MemberGroupAgreementDivisionCoveragesCoverages mem4186
		on mem4185.DivisionCoverageID = mem4186.DivisionCoverageID
	inner join DataIOGeneric_API3 mem4157
		on mem4157.mapjobid = @intjobid
			and mem4186.CoverageID = mem4157.Field53
			and mem4157.maprecordtype = 'cp2'

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, 'Loaded #MemberGroupAgreementDivisionCoveragesCoveragesCoveragePremium'      


insert into #MemberEarnings
select mem4148.MemberID,
	mem4155.Field40 as EarningsID,
	mem4155.Field42 as earningsDefinition,
	mem4155.Field45 as salary,
	mem4155.Field44 as salaryMode
from #Member mem4148
	inner join DataIOGeneric_API3 mem4155
		on mem4155.mapjobid = @intjobid
			and mem4148.MemberID = mem4155.Field41
			and mem4155.maprecordtype = 'e'

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, 'Loaded #MemberEarnings'      


insert into #MemberPayrollFrequencySourceSystem
select mem4148.MemberID,
	mem4155.EarningsID,
	mem4156.Field46 as PayrollFrequencySourceSystemID,
	mem4156.Field48 as sourceSystemLabel
from #Member mem4148
	inner join #MemberEarnings mem4155
		on mem4148.MemberID = mem4155.MemberID
	inner join DataIOGeneric_API3 mem4156
		on mem4156.mapjobid = @intjobid
			and mem4155.EarningsID = mem4156.Field47
			and mem4156.maprecordtype = 'pfss'

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, 'Loaded #MemberPayrollFrequencySourceSystem'      


insert into #MemberDependent
select mem4164.Field81 as DependentID,
	mem4148.MemberID,
	mem4164.Field83 as indexField,
	mem4164.Field84 as relationshipToMember,
	convert(datetime,mem4164.Field86) as dateOfBirth,
	left(ltrim(rtrim(mem4164.Field87)),1) as gender,
	case
		when ltrim(rtrim(mem4164.Field88)) != ''
			then convert(datetime,mem4164.Field88)
	end as terminationDate
from #Member mem4148
	inner join DataIOGeneric_API3 mem4164
		on mem4164.mapjobid = @intjobid
			and mem4148.MemberID = mem4164.Field82
			and mem4164.maprecordtype = 'DPNDTS'

delete
from #MemberDependent
where isnull(terminationDate,'99991231') != '99991231'

create index ix_MemberDependent_MemberID on #MemberDependent (MemberID)

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, 'Loaded #MemberDependent'      


insert into #MemberDependentPersonName
select mem4148.MemberID,
	mem4165.Field89 as PersonNameID,
	mem4164.DependentID,
	mem4165.Field91 as firstName,
	mem4165.Field92 as middleNames,
	mem4165.Field93 as lastName
from #Member mem4148
	inner join #MemberDependent mem4164
		on mem4148.MemberID = mem4164.MemberID
	inner join DataIOGeneric_API3 mem4165
		on mem4165.mapjobid = @intjobid
			and mem4164.DependentID = mem4165.Field90
			and mem4165.maprecordtype = 'PN2'

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, 'Loaded #MemberDependentPersonName'      

insert into #MemberSearchMember
select mem4176.Field1 as MemberID,
	mem4176.Field2 as personEnterpriseIdentifier,
	mem4176.Field3 as personDisplayName,
	convert(datetime,mem4176.Field4) as dateOfBirth,
	mem4176.Field5 as clientEmployeeIdentifierType,
	mem4176.Field6 as clientEmployeeIdentifier,
	mem4176.Field7 as socialSecurityNumber,
	mem4176.Field8 as memberStatus,
	mem4176.Field10 as memberType,
	convert(datetime,mem4176.Field11) as terminationDate
from DataIOGeneric_API5 mem4176
where mem4176.mapJobID = @intJobID
	and mem4176.mapRecordType = 'MBR'

create index ix_MemberSearchMember_MemberID on #MemberSearchMember (MemberID)

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, 'Loaded #MemberSearchMember'      


insert into #MemberSearchMemberEarnings
select mem4209.Field22 as earningsID,
	#MemberSearchMember.MemberID,
	mem4209.Field24 as salaryMode,
	mem4209.Field25 as salary,
	mem4209.Field26 as weeklyWorkHours
from #MemberSearchMember
	inner join DataIOGeneric_API5 mem4209
		on mem4209.mapJobID = @intJobID
			and mem4209.mapRecordType = 'MSE'
			and #MemberSearchMember.MemberID = mem4209.Field23

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, 'Loaded #MemberSearchMemberEarnings'      

insert into #OpenEnrollment
select mem4196.Field1 as openEnrollmentID,
	mem4196.Field2 as policy,
	mem4196.Field3 as packageIdentifier,
	mem4196.Field4 as productIdentifier,
	mem4196.Field5 as userIdentifier,
	convert(datetime,mem4196.Field6) as effectiveDate,
	convert(datetime,mem4196.Field7) as beginDate,
	convert(datetime,mem4196.Field8) as endDate
from DataIOGeneric_API6 mem4196
where mem4196.mapJobID = @intJobID
	and mem4196.mapRecordType = 'OEL'

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, 'Loaded #OpenEnrollment'      


--insert into #MemberRecordMetadata
--select mem4148.MemberID,
--	mem4166.Field137 as RecordMetadataID,
--	convert(datetime,mem4166.Field139) as recordCreatedDate,
--	convert(datetime,mem4166.Field140) as recordUpdatedDate,
--	mem4166.Field141 as recordCreatedByIdentifier,
--	mem4166.Field142 as recordUpdatedByIdentifier
--from #Member mem4148
--	inner join DataIOGeneric_API3 mem4166
--		on mem4166.mapjobid = @intjobid
--			and mem4148.MemberID = mem4166.Field138
--			and mem4166.maprecordtype = 'RMD'

insert into #GroupMembers
select distinct #GroupDivisions.GroupDivision_ID,
	#Member.MemberID,
	#GroupDivisions.AgreementIdentifier
from #Member
	inner join #MemberGroupAgreementCoverages
		on #Member.MemberID = #MemberGroupAgreementCoverages.MemberID
	inner join #GroupDivisions
		on #MemberGroupAgreementCoverages.agreementIdentifier = #GroupDivisions.AgreementIdentifier

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, 'Loaded #GroupMembers'      


insert into #GroupMemberDependent
select #GroupMembers.GroupMemberID,
	#MemberDependent.MemberID,
	#MemberDependent.DependentID,
	#MemberDependent.indexField,
	#MemberDependent.relationshipToMember,
	#MemberDependent.dateOfBirth,
	#MemberDependent.gender,
	#MemberDependent.terminationDate
from #MemberDependent
	inner join #GroupMembers
		on #MemberDependent.MemberID = #GroupMembers.MemberID

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, 'Loaded #GroupMemberDependent'      

insert into #MemberDependentCoverageWithIdentity
select distinct #GroupDivisions.GroupDivision_ID,
	#GroupMemberDependent.GroupMemberDependentID,
	#MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverageProduct.productGroupName,
	#MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverage.firstCoverageCode,
	#MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverage.secondCoverageCode,
	#MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverage.choiceCode,
	#MemberGroupAgreementDivisionCoveragesCoverages.effectiveDate,
	#MemberGroupAgreementDivisionCoveragesCoverages.terminationDate,
	0
from #Member
		inner join #MemberSummary
			on #Member.MemberID = #MemberSummary.MemberID
		inner join #MemberDependent
			on #Member.MemberID = #MemberDependent.MemberID
		inner join #MemberDependentPersonName
			on #MemberDependent.DependentID = #MemberDependentPersonName.DependentID
		inner join #MemberPerson
			on #Member.MemberID = #MemberPerson.MemberID
		inner join #MemberPersonName
			on #MemberPerson.PersonID = #MemberPersonName.PersonID
		inner join #MemberGroupAgreementCoverages
			on #Member.MemberID = #MemberGroupAgreementCoverages.MemberID
		inner join #MemberGroupAgreementDivisionCoverages
			on #MemberGroupAgreementCoverages.GroupAgreementCoverageID = #MemberGroupAgreementDivisionCoverages.GroupAgreementCoverageID
		inner join #MemberGroupAgreementDivisionCoveragesCoverages
			on #MemberGroupAgreementDivisionCoverages.DivisionCoverageID = #MemberGroupAgreementDivisionCoveragesCoverages.DivisionCoverageID
		inner join #MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverage
			on #MemberGroupAgreementDivisionCoveragesCoverages.CoverageID = #MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverage.CoverageID
				and (
						(#MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverage.InsuredTypeCode in ('Employee Plus One Dependent', 
																'Employee Plus One Adult',
																'Employee Plus Spouse',
																'Employee Plus Family')
							and #MemberDependent.relationshipToMember = 'spouse')
					or
					(
						(#MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverage.InsuredTypeCode in ('Employee Plus Children', 
																'Employee Plus Family',
																'Employee Plus 1 Child')
							and #MemberDependent.relationshipToMember = 'child')

					)
				)
		inner join #MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverageProduct
			on #MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverage.PlanProductCoverageID = #MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverageProduct.PlanProductCoverageID
		inner join #GroupDivisions
			on #MemberGroupAgreementCoverages.agreementIdentifier = #GroupDivisions.AgreementIdentifier
		inner join #GroupMembers
			on #Member.MemberID = #GroupMembers.MemberID
				and #GroupDivisions.GroupDivision_ID = #GroupMembers.GroupDivision_ID
		inner join #GroupMemberDependent
			on #GroupMembers.GroupMemberID = #GroupMemberDependent.GroupMemberID
				and #MemberDependent.DependentID = #GroupMemberDependent.DependentID

union

select distinct #GroupDivisions.GroupDivision_ID,
	#GroupMemberDependent.GroupMemberDependentID,
	#MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverageProduct.productGroupName,
	#MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverage.firstCoverageCode,
	#MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverage.secondCoverageCode,
	#MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverage.choiceCode,
	#MemberGroupAgreementDivisionCoveragesCoverages.effectiveDate,
	#MemberGroupAgreementDivisionCoveragesCoverages.terminationDate,
	#MemberGroupAgreementDivisionCoveragesCoverages.volumeAmount
from #Member
		inner join #MemberSummary
			on #Member.MemberID = #MemberSummary.MemberID
		inner join #MemberDependent
			on #Member.MemberID = #MemberDependent.MemberID
		inner join #MemberDependentPersonName
			on #MemberDependent.DependentID = #MemberDependentPersonName.DependentID
		inner join #MemberPerson
			on #Member.MemberID = #MemberPerson.MemberID
		inner join #MemberPersonName
			on #MemberPerson.PersonID = #MemberPersonName.PersonID
		inner join #MemberGroupAgreementCoverages
			on #Member.MemberID = #MemberGroupAgreementCoverages.MemberID
		inner join #MemberGroupAgreementDivisionCoverages
			on #MemberGroupAgreementCoverages.GroupAgreementCoverageID = #MemberGroupAgreementDivisionCoverages.GroupAgreementCoverageID
		inner join #MemberGroupAgreementDivisionCoveragesCoverages
			on #MemberGroupAgreementDivisionCoverages.DivisionCoverageID = #MemberGroupAgreementDivisionCoveragesCoverages.DivisionCoverageID
		inner join #MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverage
			on #MemberGroupAgreementDivisionCoveragesCoverages.CoverageID = #MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverage.CoverageID
		inner join #MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverageDependents
			on #MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverage.PlanProductCoverageID = #MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverageDependents.PlanProductCoverageID
				and #MemberDependent.indexField = #MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverageDependents.indexField
		inner join #MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverageProduct
			on #MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverage.PlanProductCoverageID = #MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverageProduct.PlanProductCoverageID
		inner join #GroupDivisions
			on #MemberGroupAgreementCoverages.agreementIdentifier = #GroupDivisions.AgreementIdentifier
		inner join #GroupMembers
			on #Member.MemberID = #GroupMembers.MemberID
				and #GroupDivisions.GroupDivision_ID = #GroupMembers.GroupDivision_ID
		inner join #GroupMemberDependent
			on #GroupMembers.GroupMemberID = #GroupMemberDependent.GroupMemberID
				and #MemberDependent.DependentID = #GroupMemberDependent.DependentID

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, 'Loaded #MemberDependentCoverageWithIdentity'      


	insert into #PlanProductCoverageIDs
	select ROW_NUMBER() over (partition by DivisionCoverageID,productName order by PlanProductCoverageID),
		DivisionCoverageID,
		PlanProductCoverageID,
		productName
	from #GroupDivisionCoverageCoveragesPlanProductCoverageProduct

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, 'Loaded #PlanProductCoverageIDs'      

	
insert into #Enrollments
select distinct	
	#PlanProductCoverageIDs.IdentityID,
	#PlanProductCoverageIDs.PlanProductCoverageID,
	#GroupDivisionCoverages.DivisionCoverageID,
	 #GroupDivisionCoverages.GroupDivision_ID,
	 #GroupDivisionCoverages.divisionIdentifier,
	 #GroupDivisionCoverages.divisionClassCode,
	 #GroupDivisionCoverageCoveragesEligibilityClass.eligibilityClassCode,
	 #GroupDivisionCoverageCoveragesEligibilityClass.eligibilityClassName,
	 #GroupDivisionCoverageCoveragesPlanProductCoverageProduct.productName,
	 #GroupDivisionCoverageCoveragesPlanProductCoverageProduct.productGroupName,
	 convert(varchar(10),#GroupDivisionCoverageCoveragesPlanProductCoverage.coverageEffectiveDate,112),
	 convert(varchar(10),#GroupDivisionCoverageCoveragesPlanProductCoverage.coverageTerminationDate,112),
	 convert(varchar(10),#GroupDivisionCoverages.divisionEffectiveDate,112),
	 convert(varchar(10),#GroupDivisionCoverages.divisionTerminationDate,112),
	 #GroupDivisions.agreementIdentifier,
	 #GroupDivisionCoverageCoveragesPlanProductCoverageProduct.packageIdentifier,
	 #GroupDivisionCoverageCoveragesPlanProductCoverageProduct.productIdentifier
	From #GroupDivisions
		inner join #GroupDivisionCoverages
			on #GroupDivisions.GroupDivision_ID = #GroupDivisionCoverages.GroupDivision_ID		
		inner join #GroupDivisionCoverageCoverages
			on #GroupDivisionCoverages.DivisionCoverageID = #GroupDivisionCoverageCoverages.DivisionCoverageID
		inner join #GroupDivisionCoverageCoveragesEligibilityClass
			on #GroupDivisionCoverageCoverages.CoverageID = #GroupDivisionCoverageCoveragesEligibilityClass.CoverageID
		inner join #GroupDivisionCoverageCoveragesPlanProductCoverage
			on #GroupDivisionCoverageCoverages.CoverageID = #GroupDivisionCoverageCoveragesPlanProductCoverage.CoverageID
		inner join #GroupDivisionCoverageCoveragesPlanProductCoverageProduct
			on #GroupDivisionCoverageCoveragesPlanProductCoverage.PlanProductCoverageID = #GroupDivisionCoverageCoveragesPlanProductCoverageProduct.PlanProductCoverageID
		inner join #PlanProductCoverageIDs
			on #GroupDivisionCoverageCoveragesPlanProductCoverage.PlanProductCoverageID = #PlanProductCoverageIDs.PlanProductCoverageID
				and #GroupDivisionCoverageCoveragesPlanProductCoverageProduct.productName = #PlanProductCoverageIDs.productName

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, 'Loaded #Enrollments'      


insert into #Plans
select #GroupDivisionCoverageCoveragesPlanProductCoverage.PlanProductCoverageID,
	 #GroupDivisionCoverageCoveragesPlanProductCoverage.DivisionCoverageID,
	 #GroupDivisionCoverageCoveragesPlanProductCoverage.secondCoverageCode,
	 #GroupDivisionCoverageCoveragesPlanProductCoverageProduct.productName,
	 #GroupDivisionCoverageCoveragesPlanProductCoverageProduct.productGroupName,
	 #GroupDivisionCoverageCoveragesPlanProductCoverage.firstCoverageCode,
	 #GroupDivisionCoverageCoveragesPlanProductCoverage.choiceCode,
	 convert(varchar(10),#GroupDivisionCoverageCoveragesPlanProductCoverage.productEffectiveDate,112),
	 convert(varchar(10),#GroupDivisionCoverageCoveragesPlanProductCoverage.productTerminationDate,112),
	 replace(replace(#GroupDivisionCoverageCoveragesPlanProductCoverage.insuredTypeCode,' Plus ',''),' ','')
	
	From #GroupDivisions
		inner join #GroupDivisionCoverages
			on #GroupDivisions.GroupDivision_ID = #GroupDivisionCoverages.GroupDivision_ID		
		inner join #GroupDivisionCoverageCoverages
			on #GroupDivisionCoverages.DivisionCoverageID = #GroupDivisionCoverageCoverages.DivisionCoverageID
		inner join #GroupDivisionCoverageCoveragesEligibilityClass
			on #GroupDivisionCoverageCoverages.CoverageID = #GroupDivisionCoverageCoveragesEligibilityClass.CoverageID
		inner join #GroupDivisionCoverageCoveragesPlanProductCoverage
			on #GroupDivisionCoverageCoverages.CoverageID = #GroupDivisionCoverageCoveragesPlanProductCoverage.CoverageID
		inner join #GroupDivisionCoverageCoveragesPlanProductCoverageProduct
			on #GroupDivisionCoverageCoveragesPlanProductCoverage.PlanProductCoverageID = #GroupDivisionCoverageCoveragesPlanProductCoverageProduct.PlanProductCoverageID
		inner join #GroupAgreementsAgreement
			on #GroupDivisions.AgreementIdentifier = #GroupAgreementsAgreement.agreementIdentifier
		inner join #GroupAgreementsEligiblityClass
			on #GroupAgreementsEligiblityClass.GroupAgreement_ID = #GroupAgreementsAgreement.GroupAgreement_ID
		inner join #GroupAgreementsEligibilityClassProducts
			on #GroupAgreementsEligibilityClassProducts.EligibilityClassID = #GroupAgreementsEligiblityClass.EligibilityClassID
		inner join #GroupAgreementsEligibilityClassProductCoverages
			on #GroupAgreementsEligibilityClassProductCoverages.ProductsID = #GroupAgreementsEligibilityClassProducts.ProductsID
				and #GroupAgreementsEligibilityClassProductCoverages.insuredTypeCode = #GroupDivisionCoverageCoveragesPlanProductCoverage.insuredTypeCode
				and #GroupAgreementsEligibilityClassProductCoverages.firstCoverageCode = #GroupDivisionCoverageCoveragesPlanProductCoverage.firstCoverageCode
		inner join #GroupAgreementsEligibilityClassProductsProduct
			on #GroupAgreementsEligibilityClassProducts.ProductsID = #GroupAgreementsEligibilityClassProductsProduct.ProductsID
				and #GroupAgreementsEligibilityClassProductsProduct.productGroupName = #GroupDivisionCoverageCoveragesPlanProductCoverageProduct.productGroupName

	update #Plans
	set productTerminationDate = null
	where productTerminationDate = '99991231'

	EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, 'Loaded #Plans'      


	/********************************************************************************************
	Create detail records
	********************************************************************************************/
	Set @varLogMsg = 'Create header records'

		          
	Insert Into DataIOGeneric_API4 (                        
	 mapJobID,                        
	 mapJobRunLogID,                        
	 mapDirectionFlag,                        
	 mapSystemID,                        
	 mapClientID,                        
	 mapRecordType,                        
	 mapActionCode,                        
	 mapErrorCode,                        
	 KeyField1,                        
	 KeyField2,                        
	 KeyField3
	,Field1
	,Field2
	,Field3
	,Field4
	,Field5
	,Field6
	,Field7
	,Field8
	,Field9
	,Field10
	,Field11
	,Field12
	,Field13
	,Field14
	,Field15
	,Field16
	,Field17
	,Field18
	,Field19
	)
	Select Distinct                      
	 @intJobID,              -- mapJobID                      
	 @intJobRunLogID,            -- mapJobRunLogID          
	 0,                -- mapDirectionFlag                      
	 @intSystemID,             -- mapSystemID                      
	 @intClientID,             -- mapClientID                                 
	 'H',               -- mapRecordType                                   
	 NULL,               -- mapActionCode                      
	 NULL,               -- mapErrorCode                
	 'H' + #GroupDivisions.GroupDivision_ID,
	 'H' + #GroupDivisions.GroupDivision_ID,
	 1,
	 #GroupDivisions.GroupDivision_ID,
	 ClientLegalName,
	 AgreementIdentifier,
	 @OrganizationEnterpriseID,
	 null,
	 null,
	 null,
	 null,
	 null,
	 null,
	 null,
	 null,
	 #GroupDivisionCoveragePostalAddresses.addressLineOne,
	 #GroupDivisionCoveragePostalAddresses.addressLineTwo,
	 #GroupDivisionCoveragePostalAddresses.city,
	 #GroupDivisionCoveragePostalAddresses.region,
	 #GroupDivisionCoveragePostalAddresses.postalCode,
	 #GroupDivisions.GroupDivision_ID,
	 #GroupDivisions.GroupDivision_ID
	From #GroupDivisions 
		inner join #GroupDivisionCoverages
			on #GroupDivisions.GroupDivision_ID = #GroupDivisionCoverages.GroupDivision_ID
			and #GroupDivisionCoverages.DivisionCoverageID = (select min(diccov2.DivisionCoverageID)
																		from #GroupDivisionCoverages diccov2
																		where #GroupDivisionCoverages.GroupDivision_ID = diccov2.GroupDivision_ID)
		inner join #GroupDivisionCoveragePostalAddresses
			on #GroupDivisionCoverages.DivisionCoverageID = #GroupDivisionCoveragePostalAddresses.DivisionCoverageID

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	Set @varLogMsg = 'Create enrollment records'

   
	Insert Into DataIOGeneric_API4 (                        
	 mapJobID,                        
	 mapJobRunLogID,                        
	 mapDirectionFlag,                        
	 mapSystemID,                        
	 mapClientID,                        
	 mapRecordType,                        
	 mapActionCode,                        
	 mapErrorCode,                        
	 KeyField1,                        
	 KeyField2,                        
	 KeyField3
	,Field20
	,Field21
	,Field22
	,Field23
	,Field24
	,Field25
	,Field26
	,Field27
	,Field28
	,Field29
	,Field30
	,Field31
	,Field32
	,Field33
	,Field34
	)
	Select Distinct                      
		 @intJobID,              -- mapJobID                      
		 @intJobRunLogID,            -- mapJobRunLogID          
		 0,                -- mapDirectionFlag                      
		 @intSystemID,             -- mapSystemID                      
		 @intClientID,             -- mapClientID                                 
		 'E',               -- mapRecordType                                   
		 NULL,               -- mapActionCode                      
		 NULL,               -- mapErrorCode                
		 'E' + DivisionCoverageID,
		 'E' + DivisionCoverageID,
		 2,
		 DivisionCoverageID,
		 GroupDivision_ID,
		 divisionIdentifier,
		 divisionClassCode,
		 eligibilityClassCode,
		 eligibilityClassName,
		 productGroupName,
		 coverageEffectiveDate,
		 coverageTerminationDate,
		 divisionEffectiveDate,
		 divisionTerminationDate,
		 convert(varchar(10),#OpenEnrollment.beginDate,112),
		 convert(varchar(10),#OpenEnrollment.endDate,112),
		 'Terminate based on customer request',
		 EnrollmentsID
	from #Enrollments
		left join #OpenEnrollment
			on #Enrollments.agreementIdentifier = #OpenEnrollment.Policy
				and #Enrollments.packageIdentifier = #OpenEnrollment.packageIdentifier
				and #Enrollments.productIdentifier = #OpenEnrollment.productIdentifier
				and isnull(#Enrollments.coverageTerminationDate,'99991231') >= GETDATE()


	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	Set @varLogMsg = 'Create plan records'
	      

	Insert Into DataIOGeneric_API4 (                        
	 mapJobID,                        
	 mapJobRunLogID,                        
	 mapDirectionFlag,                        
	 mapSystemID,                        
	 mapClientID,                        
	 mapRecordType,                        
	 mapActionCode,                        
	 mapErrorCode,                        
	 KeyField1,                        
	 KeyField2,                        
	 KeyField3
	,Field35
	,Field36
	,Field37
	,Field38
	,Field39
	,Field40
	,Field41
	,Field42
	,Field43
	,Field44
	)

	Select Distinct                      
	 @intJobID,              -- mapJobID                      
	 @intJobRunLogID,            -- mapJobRunLogID          
	 0,                -- mapDirectionFlag                      
	 @intSystemID,             -- mapSystemID                      
	 @intClientID,             -- mapClientID                                 
	 'P',               -- mapRecordType                                   
	 NULL,               -- mapActionCode                      
	 NULL,               -- mapErrorCode                
	 'P' + #Plans.PlanProductCoverageID,
	 'P' + #Plans.PlanProductCoverageID,
	 3,
	 #Plans.PlanProductCoverageID,
	 #Enrollments.EnrollmentsID,
	 #Plans.secondCoverageCode,
	 #Plans.productGroupName,
	 #Plans.firstCoverageCode,
	 #Plans.ChoiceCode,
	 #Plans.productEffectiveDate,
	 #Plans.productTerminationDate,
	 null,
	 #Plans.insuredTypeCode
	from #Enrollments
		inner join #Plans
			on #Enrollments.DivisionCoverageID = #Plans.DivisionCoverageID
				and #Enrollments.productName = #Plans.productName
		inner join #PlanProductCoverageIDs
			on #Enrollments.PlanProductCoverageID = #PlanProductCoverageIDs.PlanProductCoverageID 
				and #Plans.PlanProductCoverageID = #PlanProductCoverageIDs.PlanProductCoverageID
				and #Enrollments.DivisionCoverageID = #PlanProductCoverageIDs.DivisionCoverageID
				and #plans.productName = #PlanProductCoverageIDs.productName

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	Set @varLogMsg = 'Create member records'


	Insert Into DataIOGeneric_API4 (                        
	 mapJobID,                        
	 mapJobRunLogID,                        
	 mapDirectionFlag,                        
	 mapSystemID,                        
	 mapClientID,                        
	 mapRecordType,                        
	 mapActionCode,                        
	 mapErrorCode,                        
	 KeyField1,                        
	 KeyField2,                        
	 KeyField3
	,Field45
	,Field46
	,Field47
	,Field48
	,Field49
	,Field50
	,Field51
	,Field52
	,Field53
	,Field54
	,Field55
	,Field56
	,Field57
	,Field58
	,Field59
	,Field60
	,Field61
	,Field62
	,Field63
	,Field64
	,Field65
	,Field66
	,Field67
	,Field68
	,Field69
	,Field70
	,Field71
	,Field72
	)
	Select Distinct                      
	 @intJobID,              -- mapJobID                      
	 @intJobRunLogID,            -- mapJobRunLogID          
	 0,                -- mapDirectionFlag                      
	 @intSystemID,             -- mapSystemID                      
	 @intClientID,             -- mapClientID                                 
	 'M',               -- mapRecordType                                   
	 NULL,               -- mapActionCode                      
	 NULL,               -- mapErrorCode                
	 'M' + convert(varchar(10),#GroupMembers.GroupMemberID),
	 'M' + convert(varchar(10),#GroupMembers.GroupMemberID),
	 2,
	#GroupMembers.GroupMemberID,
	#GroupMembers.GroupDivision_ID,
	#MemberPerson.socialSecurityNumber,
	right(#MemberGroupAgreementDivisionCoverages.divisionDisplayIdentifier,4),
	null,
	#MemberGroupAgreementDivisionCoveragesCoveragesEligibilityClass.eligibilityClassCode,
	convert(varchar(10),#Member.dateOfHire,112),
	convert(varchar(10),#MemberSummary.terminationDate,112),
	#MemberSummary.memberStatus,
	#MemberSearchMemberEarnings.weeklyWorkHours,
	null,
	#MemberEarnings.salary,
	#MemberEarnings.salaryMode,
	#MemberPersonName.firstName,
	#MemberPersonName.middleNames,
	#MemberPersonName.lastName,
	convert(varchar(10),#MemberPerson.dateOfBirth,112),
	#MemberPerson.socialSecurityNumber,
	null,
	null,
	#MemberPersonPostalAddresses.addressLineOne,
	#MemberPersonPostalAddresses.addressLineTwo,
	#MemberPersonPostalAddresses.city,
	#MemberPersonPostalAddresses.region,
	#MemberPersonPostalAddresses.postalCode,
	#MemberPerson.gender,
	#GroupMembers.GroupMemberID,
	#GroupMembers.GroupMemberID
	from #Member
		inner join #MemberSummary
			on #Member.MemberID = #MemberSummary.MemberID
		inner join #MemberPerson
			on #Member.MemberID = #MemberPerson.MemberID
		left join #MemberEarnings
			on #Member.MemberID = #MemberEarnings.MemberID
		inner join #MemberPersonName
			on #MemberPerson.PersonID = #MemberPersonName.PersonID
		left join #MemberPersonPostalAddresses
			on #MemberPerson.PersonID = #MemberPersonPostalAddresses.PersonID
		inner join #MemberGroupAgreementCoverages
			on #Member.MemberID = #MemberGroupAgreementCoverages.MemberID
		inner join #MemberGroupAgreementDivisionCoverages
			on #MemberGroupAgreementCoverages.GroupAgreementCoverageID = #MemberGroupAgreementDivisionCoverages.GroupAgreementCoverageID
		inner join #MemberGroupAgreementDivisionCoveragesCoverages
			on #MemberGroupAgreementDivisionCoverages.DivisionCoverageID = #MemberGroupAgreementDivisionCoveragesCoverages.DivisionCoverageID
		inner join #MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverage
			on #MemberGroupAgreementDivisionCoveragesCoverages.CoverageID = #MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverage.CoverageID
		inner join #MemberGroupAgreementDivisionCoveragesCoveragesEligibilityClass
			on #MemberGroupAgreementDivisionCoveragesCoverages.CoverageID = #MemberGroupAgreementDivisionCoveragesCoveragesEligibilityClass.CoverageID

		inner join #GroupDivisions
			on #MemberGroupAgreementCoverages.agreementIdentifier = #GroupDivisions.AgreementIdentifier
		inner join #GroupMembers
			on #Member.MemberID = #GroupMembers.MemberID
				and #GroupDivisions.GroupDivision_ID = #GroupMembers.GroupDivision_ID
		left join #MemberSearchMember
			on #MemberSummary.personEnterpriseIdentifier = #MemberSearchMember.personEnterpriseIdentifier
		left join #MemberSearchMemberEarnings
			on #MemberSearchMember.MemberID = #MemberSearchMemberEarnings.MemberID

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	Set @varLogMsg = 'Create member coverage records'


	Insert Into DataIOGeneric_API4 (                        
	 mapJobID,                        
	 mapJobRunLogID,                        
	 mapDirectionFlag,                        
	 mapSystemID,                        
	 mapClientID,                        
	 mapRecordType,                        
	 mapActionCode,                        
	 mapErrorCode,                        
	 KeyField1,                        
	 KeyField2,                        
	 KeyField3
	,Field73
	,Field74
	,Field75
	,Field76
	,Field77
	,Field78
	,Field79
	,Field80
	,Field81
	)
	Select Distinct                      
	 @intJobID,              -- mapJobID                      
	 @intJobRunLogID,            -- mapJobRunLogID          
	 0,                -- mapDirectionFlag                      
	 @intSystemID,             -- mapSystemID                      
	 @intClientID,             -- mapClientID                                 
	 'MC',               -- mapRecordType                                   
	 NULL,               -- mapActionCode                      
	 NULL,               -- mapErrorCode                
	 'MC' + #MemberGroupAgreementDivisionCoveragesCoverages.CoverageID,
	 'MC' + #MemberGroupAgreementDivisionCoveragesCoverages.CoverageID,
	 3,
	#MemberGroupAgreementDivisionCoveragesCoverages.CoverageID,
	#GroupMembers.GroupMemberID,
	#MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverageProduct.productGroupName,
	#MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverage.firstCoverageCode,
	#MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverage.secondCoverageCode,
	convert(varchar(10),#MemberGroupAgreementDivisionCoveragesCoverages.effectiveDate,112),
	convert(varchar(10),#MemberGroupAgreementDivisionCoveragesCoverages.terminationDate,112),
	#MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverage.choiceCode,
	#MemberGroupAgreementDivisionCoveragesCoverages.volumeAmount
from #Member
		inner join #MemberSummary
			on #Member.MemberID = #MemberSummary.MemberID
		inner join #MemberPerson
			on #Member.MemberID = #MemberPerson.MemberID
		inner join #MemberPersonName
			on #MemberPerson.PersonID = #MemberPersonName.PersonID
		inner join #MemberGroupAgreementCoverages
			on #Member.MemberID = #MemberGroupAgreementCoverages.MemberID
		inner join #MemberGroupAgreementDivisionCoverages
			on #MemberGroupAgreementCoverages.GroupAgreementCoverageID = #MemberGroupAgreementDivisionCoverages.GroupAgreementCoverageID
		inner join #MemberGroupAgreementDivisionCoveragesCoverages
			on #MemberGroupAgreementDivisionCoverages.DivisionCoverageID = #MemberGroupAgreementDivisionCoveragesCoverages.DivisionCoverageID
		inner join #MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverage
			on #MemberGroupAgreementDivisionCoveragesCoverages.CoverageID = #MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverage.CoverageID
				and #MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverage.insuredTypeCode in ('Employee',
																											'Family',
																											'Employee Plus Children',
																											'Employee Plus One Dependent',
																											'Employee Plus One Adult')
		inner join #MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverageProduct
			on #MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverage.PlanProductCoverageID = #MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverageProduct.PlanProductCoverageID
		inner join #MemberGroupAgreementDivisionCoveragesCoveragesEligibilityClass
			on #MemberGroupAgreementDivisionCoveragesCoverages.CoverageID = #MemberGroupAgreementDivisionCoveragesCoveragesEligibilityClass.CoverageID

		inner join #GroupDivisions
			on #MemberGroupAgreementCoverages.agreementIdentifier = #GroupDivisions.AgreementIdentifier
		inner join #GroupMembers
			on #Member.MemberID = #GroupMembers.MemberID
				and #GroupDivisions.GroupDivision_ID = #GroupMembers.GroupDivision_ID

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	Set @varLogMsg = 'Create member dependent records'


	Insert Into DataIOGeneric_API4 (                        
	 mapJobID,                        
	 mapJobRunLogID,                        
	 mapDirectionFlag,                        
	 mapSystemID,                        
	 mapClientID,                        
	 mapRecordType,                        
	 mapActionCode,                        
	 mapErrorCode,                        
	 KeyField1,                        
	 KeyField2,                        
	 KeyField3
	,Field82
	,Field83
	,Field84
	,Field85
	,Field86
	,Field87
	,Field88
	,Field89
	,Field90
	,Field91
	,Field92
	,Field93
	,Field94
	,Field95
	,Field96
	,Field97
	,Field98
	)
	Select Distinct                      
	 @intJobID,              -- mapJobID                      
	 @intJobRunLogID,            -- mapJobRunLogID          
	 0,                -- mapDirectionFlag                      
	 @intSystemID,             -- mapSystemID                      
	 @intClientID,             -- mapClientID                                 
	 'MD',               -- mapRecordType                                   
	 NULL,               -- mapActionCode                      
	 NULL,               -- mapErrorCode                
	 'MD' + #MemberDependent.DependentID,
	 'MD' + #MemberDependent.DependentID,
	 3,
	#MemberDependent.DependentID,
	#GroupMembers.GroupMemberID,
	#MemberDependentPersonName.firstName,
	#MemberDependentPersonName.middleNames,
	#MemberDependentPersonName.lastName,
	convert(varchar(10),#MemberDependent.dateOfBirth,112),
	null,
	null,
	null,
	null,
	null,
	null,
	null,
	null,
	#MemberDependent.gender,
	#MemberDependent.relationshipToMember,
	#GroupMemberDependent.GroupMemberDependentID
from #Member
		inner join #MemberSummary
			on #Member.MemberID = #MemberSummary.MemberID
		inner join #MemberDependent
			on #Member.MemberID = #MemberDependent.MemberID
		inner join #MemberDependentPersonName
			on #MemberDependent.DependentID = #MemberDependentPersonName.DependentID
		inner join #MemberPerson
			on #Member.MemberID = #MemberPerson.MemberID
		inner join #MemberPersonName
			on #MemberPerson.PersonID = #MemberPersonName.PersonID
		inner join #MemberGroupAgreementCoverages
			on #Member.MemberID = #MemberGroupAgreementCoverages.MemberID
		inner join #MemberGroupAgreementDivisionCoverages
			on #MemberGroupAgreementCoverages.GroupAgreementCoverageID = #MemberGroupAgreementDivisionCoverages.GroupAgreementCoverageID
		inner join #MemberGroupAgreementDivisionCoveragesCoverages
			on #MemberGroupAgreementDivisionCoverages.DivisionCoverageID = #MemberGroupAgreementDivisionCoveragesCoverages.DivisionCoverageID
		inner join #MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverage
			on #MemberGroupAgreementDivisionCoveragesCoverages.CoverageID = #MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverage.CoverageID
		inner join #MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverageProduct
			on #MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverage.PlanProductCoverageID = #MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverageProduct.PlanProductCoverageID
		inner join #MemberGroupAgreementDivisionCoveragesCoveragesEligibilityClass
			on #MemberGroupAgreementDivisionCoveragesCoverages.CoverageID = #MemberGroupAgreementDivisionCoveragesCoveragesEligibilityClass.CoverageID

		inner join #GroupDivisions
			on #MemberGroupAgreementCoverages.agreementIdentifier = #GroupDivisions.AgreementIdentifier
		inner join #GroupMembers
			on #Member.MemberID = #GroupMembers.MemberID
				and #GroupDivisions.GroupDivision_ID = #GroupMembers.GroupDivision_ID
		inner join #GroupMemberDependent
			on #GroupMembers.GroupMemberID = #GroupMemberDependent.GroupMemberID
				and #MemberDependent.DependentID = #GroupMemberDependent.DependentID
				and exists (select *
							from #MemberDependentCoverageWithIdentity
							where #GroupMemberDependent.GroupMemberDependentID = #MemberDependentCoverageWithIdentity.GroupMemberDependentID)

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

Set @varLogMsg = 'Create member dependent coverage records'


	Insert Into DataIOGeneric_API4 (                        
	 mapJobID,                        
	 mapJobRunLogID,                        
	 mapDirectionFlag,                        
	 mapSystemID,                        
	 mapClientID,                        
	 mapRecordType,                        
	 mapActionCode,                        
	 mapErrorCode,                        
	 KeyField1,                        
	 KeyField2,                        
	 KeyField3
	,Field99
	,Field100
	,Field101
	,Field102
	,Field103
	,Field104
	,Field105
	,Field106
	,Field107
	)
	Select Distinct                      
	 @intJobID,              -- mapJobID                      
	 @intJobRunLogID,            -- mapJobRunLogID          
	 0,                -- mapDirectionFlag                      
	 @intSystemID,             -- mapSystemID                      
	 @intClientID,             -- mapClientID                                 
	 'DC',               -- mapRecordType                                   
	 NULL,               -- mapActionCode                      
	 NULL,               -- mapErrorCode                
	 'DC' + convert(varchar(10),#MemberDependentCoverageWithIdentity.DependentCoverageID),
	 'DC' + convert(varchar(10),#MemberDependentCoverageWithIdentity.DependentCoverageID),
	 4,
	convert(varchar(10),#MemberDependentCoverageWithIdentity.DependentCoverageID),
	#MemberDependentCoverageWithIdentity.GroupMemberDependentID,
	#MemberDependentCoverageWithIdentity.productName,
	#MemberDependentCoverageWithIdentity.secondCoverageCode,
	#MemberDependentCoverageWithIdentity.firstCoverageCode,
	#MemberDependentCoverageWithIdentity.choiceCode,
	convert(varchar(10),#MemberDependentCoverageWithIdentity.coverageEffectiveDate,112),
	convert(varchar(10),#MemberDependentCoverageWithIdentity.terminationDate,112),
	#MemberDependentCoverageWithIdentity.volumeAmount
from #MemberDependentCoverageWithIdentity

	Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

	Set @varLogMsg = 'Create error records'


	Insert Into DataIOGeneric_API4 (                        
	 mapJobID,                        
	 mapJobRunLogID,                        
	 mapDirectionFlag,                        
	 mapSystemID,                        
	 mapClientID,                        
	 mapRecordType,                        
	 mapActionCode,                        
	 mapErrorCode,                        
	 KeyField1,                        
	 KeyField2,                        
	 KeyField3,
	Field1,
	Field2
	)
	Select Distinct                      
	 @ErrorJobID,              -- mapJobID                      
	 @intJobRunLogID,            -- mapJobRunLogID          
	 0,                -- mapDirectionFlag                      
	 @intSystemID,             -- mapSystemID                      
	 @intClientID,             -- mapClientID                                 
	 'ERR',               -- mapRecordType                                   
	 NULL,               -- mapActionCode                      
	 NULL,               -- mapErrorCode                
	 'ERR1',
	 'ERR1',
	 'ERR1',
	 @OrganizationEnterpriseID,
	 'Blank JSON file'
where not exists (select *
				from #GroupAgreements)
	or not exists (select *
				from #GroupDivisions)
	or not exists (select *
				from #Member)


	Insert Into DataIOGeneric_API4 (                        
	 mapJobID,                        
	 mapJobRunLogID,                        
	 mapDirectionFlag,                        
	 mapSystemID,                        
	 mapClientID,                        
	 mapRecordType,                        
	 mapActionCode,                        
	 mapErrorCode,                        
	 KeyField1,                        
	 KeyField2,                        
	 KeyField3,
	 Field1,
	 Field2,
	 Field3,
	 Field4,
	 Field5,
	 Field6
	)
	Select Distinct                      
	 @ErrorJobID,              -- mapJobID                      
	 @intJobRunLogID,            -- mapJobRunLogID          
	 0,                -- mapDirectionFlag                      
	 @intSystemID,             -- mapSystemID                      
	 @intClientID,             -- mapClientID                                 
	 'ERR',               -- mapRecordType                                   
	 NULL,               -- mapActionCode                      
	 NULL,               -- mapErrorCode                
	 'ERR2',
	 'ERR2',
	 'ERR2',
	 @OrganizationEnterpriseID,
	 'Blank SSN',
	 #MemberPersonName.firstName,
	 #MemberPersonName.middleNames,
	 #MemberPersonName.lastName,
	 convert(varchar(10),#MemberPerson.dateOfBirth,101)
from #MemberPerson
	inner join #MemberPersonName
		on #MemberPerson.PersonID = #MemberPersonName.PersonID
where ltrim(rtrim(isnull(socialSecurityNumber,''))) = ''

	Insert Into DataIOGeneric_API4 (                        
	 mapJobID,                        
	 mapJobRunLogID,                        
	 mapDirectionFlag,                        
	 mapSystemID,                        
	 mapClientID,                        
	 mapRecordType,                        
	 mapActionCode,                        
	 mapErrorCode,                        
	 KeyField1,                        
	 KeyField2,                        
	 KeyField3,
	 Field1,
	 Field2,
	 Field3,
	 Field4,
	 Field5,
	 Field6
	)
	Select Distinct                      
	 @ErrorJobID,              -- mapJobID                      
	 @intJobRunLogID,            -- mapJobRunLogID          
	 0,                -- mapDirectionFlag                      
	 @intSystemID,             -- mapSystemID                      
	 @intClientID,             -- mapClientID                                 
	 'ERR',               -- mapRecordType                                   
	 NULL,               -- mapActionCode                      
	 NULL,               -- mapErrorCode                
	 'ERR3',
	 'ERR3',
	 'ERR3',
	 @OrganizationEnterpriseID,
	 'Member Duplicate Coverages',
	 mp1.socialSecurityNumber,
	 mpn1.firstName,
	 mpn1.middleNames,
	 mpn1.LastName
from #Member m1
		inner join #MemberSummary ms1
			on m1.MemberID = ms1.MemberID
		inner join #MemberPerson mp1
			on m1.MemberID = mp1.MemberID
		inner join #MemberPersonName mpn1
			on mp1.PersonID = mpn1.PersonID

where exists (select #GroupMembers.GroupMemberID,
	#MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverageProduct.productGroupName,
	#MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverage.firstCoverageCode,
	#MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverage.secondCoverageCode,
	convert(varchar(10),#MemberGroupAgreementDivisionCoveragesCoverages.effectiveDate,112),
	convert(varchar(10),#MemberGroupAgreementDivisionCoveragesCoverages.terminationDate,112),
	#MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverage.choiceCode,
	#MemberGroupAgreementDivisionCoveragesCoverages.volumeAmount
				from #Member
						inner join #MemberSummary
							on #Member.MemberID = #MemberSummary.MemberID
								and ms1.MemberID = #MemberSummary.MemberID
						inner join #MemberPerson
							on #Member.MemberID = #MemberPerson.MemberID
								and mp1.MemberID = #MemberPerson.MemberID
						inner join #MemberPersonName
							on #MemberPerson.PersonID = #MemberPersonName.PersonID
								and mpn1.PersonID = #MemberPersonName.PersonID
						inner join #MemberGroupAgreementCoverages
							on #Member.MemberID = #MemberGroupAgreementCoverages.MemberID
						inner join #MemberGroupAgreementDivisionCoverages
							on #MemberGroupAgreementCoverages.GroupAgreementCoverageID = #MemberGroupAgreementDivisionCoverages.GroupAgreementCoverageID
						inner join #MemberGroupAgreementDivisionCoveragesCoverages
							on #MemberGroupAgreementDivisionCoverages.DivisionCoverageID = #MemberGroupAgreementDivisionCoveragesCoverages.DivisionCoverageID
						inner join #MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverage
							on #MemberGroupAgreementDivisionCoveragesCoverages.CoverageID = #MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverage.CoverageID
								and #MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverage.insuredTypeCode in ('Employee',
																															'Family',
																															'Employee Plus Children',
																															'Employee Plus One Dependent',
																															'Employee Plus One Adult')
						inner join #MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverageProduct
							on #MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverage.PlanProductCoverageID = #MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverageProduct.PlanProductCoverageID
						inner join #MemberGroupAgreementDivisionCoveragesCoveragesEligibilityClass
							on #MemberGroupAgreementDivisionCoveragesCoverages.CoverageID = #MemberGroupAgreementDivisionCoveragesCoveragesEligibilityClass.CoverageID

						inner join #GroupDivisions
							on #MemberGroupAgreementCoverages.agreementIdentifier = #GroupDivisions.AgreementIdentifier
						inner join #GroupMembers
							on #Member.MemberID = #GroupMembers.MemberID
								and #GroupDivisions.GroupDivision_ID = #GroupMembers.GroupDivision_ID
					group by #GroupMembers.GroupMemberID,
						#MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverageProduct.productGroupName,
						#MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverage.firstCoverageCode,
						#MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverage.secondCoverageCode,
						convert(varchar(10),#MemberGroupAgreementDivisionCoveragesCoverages.effectiveDate,112),
						convert(varchar(10),#MemberGroupAgreementDivisionCoveragesCoverages.terminationDate,112),
						#MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverage.choiceCode,
						#MemberGroupAgreementDivisionCoveragesCoverages.volumeAmount
					having count(*) > 1)


	Insert Into DataIOGeneric_API4 (                        
	 mapJobID,                        
	 mapJobRunLogID,                        
	 mapDirectionFlag,                        
	 mapSystemID,                        
	 mapClientID,                        
	 mapRecordType,                        
	 mapActionCode,                        
	 mapErrorCode,                        
	 KeyField1,                        
	 KeyField2,                        
	 KeyField3,
	 Field1,
	 Field2,
	 Field3,
	 Field4,
	 Field5,
	 Field6,
	 Field7,
	 Field8,
	 Field9,
	 Field10
	)
	Select Distinct                      
	 @ErrorJobID,              -- mapJobID                      
	 @intJobRunLogID,            -- mapJobRunLogID          
	 0,                -- mapDirectionFlag                      
	 @intSystemID,             -- mapSystemID                      
	 @intClientID,             -- mapClientID                                 
	 'ERR',               -- mapRecordType                                   
	 NULL,               -- mapActionCode                      
	 NULL,               -- mapErrorCode                
	 'ERR4',
	 'ERR4',
	 'ERR4',
	 @OrganizationEnterpriseID,
	 'Dependent Duplicate Coverages',
	 #MemberPerson.socialSecurityNumber,
	 #MemberPersonName.firstName,
	 #MemberPersonName.middleNames,
	 #MemberPersonName.LastName,
	 convert(varchar(10),#MemberDependent.dateOfBirth,101),
	 #MemberDependentPersonName.firstName,
	 #MemberDependentPersonName.middleNames,
	 #MemberDependentPersonName.LastName
from #MemberDependentCoverageWithIdentity mdc1
	inner join #GroupMemberDependent
		on mdc1.GroupMemberDependentID = #GroupMemberDependent.GroupMemberDependentID
	inner join #MemberPerson
		on #GroupMemberDependent.MemberID = #MemberPerson.MemberID
	inner join #MemberPersonName
		on #MemberPerson.PersonID = #MemberPersonName.PersonID
	inner join #MemberDependent
		on #GroupMemberDependent.MemberID = #MemberDependent.MemberID
			and #GroupMemberDependent.DependentID = #MemberDependent.DependentID
	inner join #MemberDependentPersonName
		on #MemberDependent.MemberID = #MemberDependentPersonName.MemberID
			and #MemberDependent.DependentID = #MemberDependentPersonName.DependentID
where exists (select #MemberDependentCoverageWithIdentity.GroupMemberDependentID,
					#MemberDependentCoverageWithIdentity.productName,
					#MemberDependentCoverageWithIdentity.secondCoverageCode,
					#MemberDependentCoverageWithIdentity.firstCoverageCode,
					#MemberDependentCoverageWithIdentity.choiceCode,
					convert(varchar(10),#MemberDependentCoverageWithIdentity.coverageEffectiveDate,112),
					convert(varchar(10),#MemberDependentCoverageWithIdentity.terminationDate,112),
					#MemberDependentCoverageWithIdentity.volumeAmount
				from #MemberDependentCoverageWithIdentity
				where mdc1.DependentCoverageID = #MemberDependentCoverageWithIdentity.DependentCoverageID
				group by #MemberDependentCoverageWithIdentity.GroupMemberDependentID,
					#MemberDependentCoverageWithIdentity.productName,
					#MemberDependentCoverageWithIdentity.secondCoverageCode,
					#MemberDependentCoverageWithIdentity.firstCoverageCode,
					#MemberDependentCoverageWithIdentity.choiceCode,
					convert(varchar(10),#MemberDependentCoverageWithIdentity.coverageEffectiveDate,112),
					convert(varchar(10),#MemberDependentCoverageWithIdentity.terminationDate,112),
					#MemberDependentCoverageWithIdentity.volumeAmount
				having count(*) > 1)


	Insert Into DataIOGeneric_API4 (                        
	 mapJobID,                        
	 mapJobRunLogID,                        
	 mapDirectionFlag,                        
	 mapSystemID,                        
	 mapClientID,                        
	 mapRecordType,                        
	 mapActionCode,                        
	 mapErrorCode,                        
	 KeyField1,                        
	 KeyField2,                        
	 KeyField3,
	 Field1,
	 Field2,
	 Field3,
	 Field4,
	 Field5
	)
	Select Distinct                      
	 @ErrorJobID,              -- mapJobID                      
	 @intJobRunLogID,            -- mapJobRunLogID          
	 0,                -- mapDirectionFlag                      
	 @intSystemID,             -- mapSystemID                      
	 @intClientID,             -- mapClientID                                 
	 'ERR',               -- mapRecordType                                   
	 NULL,               -- mapActionCode                      
	 NULL,               -- mapErrorCode                
	 'ERR5',
	 'ERR5',
	 'ERR5',
	 @OrganizationEnterpriseID,
	 'Member has blank first name',
	 #MemberPersonName.firstName,
	 #MemberPersonName.middleNames,
	 #MemberPersonName.lastName
from #MemberPerson
	inner join #MemberPersonName
		on #MemberPerson.PersonID = #MemberPersonName.PersonID
where ltrim(rtrim(isnull(#MemberPersonName.firstName,''))) = ''



	Insert Into DataIOGeneric_API4 (                        
	 mapJobID,                        
	 mapJobRunLogID,                        
	 mapDirectionFlag,                        
	 mapSystemID,                        
	 mapClientID,                        
	 mapRecordType,                        
	 mapActionCode,                        
	 mapErrorCode,                        
	 KeyField1,                        
	 KeyField2,                        
	 KeyField3,
	 Field1,
	 Field2,
	 Field3,
	 Field4,
	 Field5,
	 Field6,
	 Field7,
	 Field8
	)
	Select Distinct                      
	 @ErrorJobID,              -- mapJobID                      
	 @intJobRunLogID,            -- mapJobRunLogID          
	 0,                -- mapDirectionFlag                      
	 @intSystemID,             -- mapSystemID                      
	 @intClientID,             -- mapClientID                                 
	 'ERR',               -- mapRecordType                                   
	 NULL,               -- mapActionCode                      
	 NULL,               -- mapErrorCode                
	 'ERR6',
	 'ERR6',
	 'ERR6',
	 @OrganizationEnterpriseID,
	 'Member dependent has blank first name',
	 #MemberPersonName.firstName,
	 #MemberPersonName.middleNames,
	 #MemberPersonName.LastName,
	 #MemberDependentPersonName.firstName,
	 #MemberDependentPersonName.middleNames,
	 #MemberDependentPersonName.LastName
from #MemberDependentCoverageWithIdentity mdc1
	inner join #GroupMemberDependent
		on mdc1.GroupMemberDependentID = #GroupMemberDependent.GroupMemberDependentID
	inner join #MemberPerson
		on #GroupMemberDependent.MemberID = #MemberPerson.MemberID
	inner join #MemberPersonName
		on #MemberPerson.PersonID = #MemberPersonName.PersonID
	inner join #MemberDependent
		on #GroupMemberDependent.MemberID = #MemberDependent.MemberID
			and #GroupMemberDependent.DependentID = #MemberDependent.DependentID
	inner join #MemberDependentPersonName
		on #MemberDependent.MemberID = #MemberDependentPersonName.MemberID
			and #MemberDependent.DependentID = #MemberDependentPersonName.DependentID
where ltrim(rtrim(isnull(#MemberDependentPersonName.firstName,''))) = ''


	Insert Into DataIOGeneric_API4 (                        
	 mapJobID,                        
	 mapJobRunLogID,                        
	 mapDirectionFlag,                        
	 mapSystemID,                        
	 mapClientID,                        
	 mapRecordType,                        
	 mapActionCode,                        
	 mapErrorCode,                        
	 KeyField1,                        
	 KeyField2,                        
	 KeyField3,
	Field1,
	Field2,
	Field3
	)
	Select Distinct                      
	 @ErrorJobID,              -- mapJobID                      
	 @intJobRunLogID,            -- mapJobRunLogID          
	 0,                -- mapDirectionFlag                      
	 @intSystemID,             -- mapSystemID                      
	 @intClientID,             -- mapClientID                                 
	 'ERR',               -- mapRecordType                                   
	 NULL,               -- mapActionCode                      
	 NULL,               -- mapErrorCode                
	 'ERRSUMMARY',
	 'ERRSUMMARY1',
	 'ERRSUMMARY1',
	 @OrganizationEnterpriseID,
	 'BlankJsonFile',
	 count(*)
from DataIOGeneric_API4
where mapJobID = @ErrorJobID
and KeyField1 = 'ERR1'


	Insert Into DataIOGeneric_API4 (                        
	 mapJobID,                        
	 mapJobRunLogID,                        
	 mapDirectionFlag,                        
	 mapSystemID,                        
	 mapClientID,                        
	 mapRecordType,                        
	 mapActionCode,                        
	 mapErrorCode,                        
	 KeyField1,                        
	 KeyField2,                        
	 KeyField3,
	Field1,
	Field2,
	Field3
	)
	Select Distinct                      
	 @ErrorJobID,              -- mapJobID                      
	 @intJobRunLogID,            -- mapJobRunLogID          
	 0,                -- mapDirectionFlag                      
	 @intSystemID,             -- mapSystemID                      
	 @intClientID,             -- mapClientID                                 
	 'ERR',               -- mapRecordType                                   
	 NULL,               -- mapActionCode                      
	 NULL,               -- mapErrorCode                
	 'ERRSUMMARY',
	 'ERRSUMMARY2',
	 'ERRSUMMARY2',
	 @OrganizationEnterpriseID,
	 'BlankSSN',
	 count(*)
from DataIOGeneric_API4
where mapJobID = @ErrorJobID
and KeyField1 = 'ERR2'


	Insert Into DataIOGeneric_API4 (                        
	 mapJobID,                        
	 mapJobRunLogID,                        
	 mapDirectionFlag,                        
	 mapSystemID,                        
	 mapClientID,                        
	 mapRecordType,                        
	 mapActionCode,                        
	 mapErrorCode,                        
	 KeyField1,                        
	 KeyField2,                        
	 KeyField3,
	Field1,
	Field2,
	Field3
	)
	Select Distinct                      
	 @ErrorJobID,              -- mapJobID                      
	 @intJobRunLogID,            -- mapJobRunLogID          
	 0,                -- mapDirectionFlag                      
	 @intSystemID,             -- mapSystemID                      
	 @intClientID,             -- mapClientID                                 
	 'ERR',               -- mapRecordType                                   
	 NULL,               -- mapActionCode                      
	 NULL,               -- mapErrorCode                
	 'ERRSUMMARY',
	 'ERRSUMMARY3',
	 'ERRSUMMARY3',
	 @OrganizationEnterpriseID,
	 'MemberDupCov',
	 count(*)
from DataIOGeneric_API4
where mapJobID = @ErrorJobID
and KeyField1 = 'ERR3'


	Insert Into DataIOGeneric_API4 (                        
	 mapJobID,                        
	 mapJobRunLogID,                        
	 mapDirectionFlag,                        
	 mapSystemID,                        
	 mapClientID,                        
	 mapRecordType,                        
	 mapActionCode,                        
	 mapErrorCode,                        
	 KeyField1,                        
	 KeyField2,                        
	 KeyField3,
	Field1,
	Field2,
	Field3
	)
	Select Distinct                      
	 @ErrorJobID,              -- mapJobID                      
	 @intJobRunLogID,            -- mapJobRunLogID          
	 0,                -- mapDirectionFlag                      
	 @intSystemID,             -- mapSystemID                      
	 @intClientID,             -- mapClientID                                 
	 'ERR',               -- mapRecordType                                   
	 NULL,               -- mapActionCode                      
	 NULL,               -- mapErrorCode                
	 'ERRSUMMARY',
	 'ERRSUMMARY4',
	 'ERRSUMMARY4',
	 @OrganizationEnterpriseID,
	 'DepDupCov',
	 count(*)
from DataIOGeneric_API4
where mapJobID = @ErrorJobID
and KeyField1 = 'ERR4'


	Insert Into DataIOGeneric_API4 (                        
	 mapJobID,                        
	 mapJobRunLogID,                        
	 mapDirectionFlag,                        
	 mapSystemID,                        
	 mapClientID,                        
	 mapRecordType,                        
	 mapActionCode,                        
	 mapErrorCode,                        
	 KeyField1,                        
	 KeyField2,                        
	 KeyField3,
	Field1,
	Field2,
	Field3
	)
	Select Distinct                      
	 @ErrorJobID,              -- mapJobID                      
	 @intJobRunLogID,            -- mapJobRunLogID          
	 0,                -- mapDirectionFlag                      
	 @intSystemID,             -- mapSystemID                      
	 @intClientID,             -- mapClientID                                 
	 'ERR',               -- mapRecordType                                   
	 NULL,               -- mapActionCode                      
	 NULL,               -- mapErrorCode                
	 'ERRSUMMARY',
	 'ERRSUMMARY5',
	 'ERRSUMMARY5',
	 @OrganizationEnterpriseID,
	 'BlankFirstName',
	 count(*)
from DataIOGeneric_API4
where mapJobID = @ErrorJobID
and KeyField1 = 'ERR5'


	Insert Into DataIOGeneric_API4 (                        
	 mapJobID,                        
	 mapJobRunLogID,                        
	 mapDirectionFlag,                        
	 mapSystemID,                        
	 mapClientID,                        
	 mapRecordType,                        
	 mapActionCode,                        
	 mapErrorCode,                        
	 KeyField1,                        
	 KeyField2,                        
	 KeyField3,
	Field1,
	Field2,
	Field3
	)
	Select Distinct                      
	 @ErrorJobID,              -- mapJobID                      
	 @intJobRunLogID,            -- mapJobRunLogID          
	 0,                -- mapDirectionFlag                      
	 @intSystemID,             -- mapSystemID                      
	 @intClientID,             -- mapClientID                                 
	 'ERR',               -- mapRecordType                                   
	 NULL,               -- mapActionCode                      
	 NULL,               -- mapErrorCode                
	 'ERRSUMMARY',
	 'ERRSUMMARY6',
	 'ERRSUMMARY6',
	 @OrganizationEnterpriseID,
	 'DepBlankFirstName',
	 count(*)
from DataIOGeneric_API4
where mapJobID = @ErrorJobID
and KeyField1 = 'ERR6'



drop table #GroupDivisions
drop table #GroupDivisionCoverages
drop table #GroupDivisionCoveragePostalAddresses
drop table #GroupDivisionCoverageCoverages
drop table #GroupDivisionCoverageCoveragesEligibilityClass
drop table #GroupDivisionCoverageCoveragesPlanProductCoverage
drop table #GroupDivisionCoverageCoveragesPlanProductCoverageProduct

drop table #GroupAgreements
drop table #GroupAgreementsAgreement
drop table #GroupAgreementsProducts
drop table #GroupAgreementsProductsProduct
drop table #GroupAgreementsEligiblityClass
drop table #GroupAgreementsEligibilityClassProducts
drop table #GroupAgreementsEligibilityClassProductsProduct
drop table #GroupAgreementsEligibilityClassProductCoverages
drop table #GroupAgreementsEligibilityClassProductsProvisions

drop table #Member
drop table #MemberSummary
drop table #CoveragePremium
drop table #MemberPerson
drop table #MemberPersonName
drop table #MemberEarnings
drop table #MemberPayrollFrequencySourceSystem
drop table #MemberDependent
drop table #MemberDependentPersonName
drop table #MemberRecordMetadata
drop table #GroupMembers
drop table #MemberDependentCoverageWithIdentity
drop table #Enrollments
drop table #Plans
drop table #PlanProductCoverageIDs
drop table #GroupMemberDependent
drop table #MemberPersonPostalAddresses

drop table #MemberGroupAgreementCoverages
drop table #MemberGroupAgreementDivisionCoverages
drop table #MemberGroupAgreementDivisionCoveragesCoverages
drop table #MemberGroupAgreementDivisionCoveragesCoveragesCoveragePremium
drop table #MemberGroupAgreementDivisionCoveragesCoveragesEligibilityClass
drop table #MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverage
drop table #MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverageProduct
drop table #MemberGroupAgreementSourceSystem
drop table #MemberGroupAgreementDivisionCoveragesCoveragesPlanProductCoverageDependents
drop table #MemberSearchMember
drop table #MemberSearchMemberEarnings
drop table #OpenEnrollment


	End Try
	
	Begin Catch
	
	--Get the SP Name from the SysObjects Table
	Select @varSPName = object_name(@@procid)

	-- Store the Error Message in the var
	Select @varMessage =
	Case @intError
		When 10 Then 'Error at ' + @varLogMsg
		Else 'General Error at #' + Cast(@intError as varchar)
	End

	--This will Raise the Error with the SP Name :: Error Message Set Above
	Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	/*************************************************************************
	Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
	Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0
	RaisError (@varMessage, 16, 1)

	End Catch
	
End




go
dba.stagetodbo
go
