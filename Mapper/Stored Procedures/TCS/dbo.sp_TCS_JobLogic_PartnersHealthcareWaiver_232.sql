CREATE PROCEDURE [stage].[sp_TCS_JobLogic_PartnersHealthcareWaiver_232]
(
	@intClientID		as int,
	@intJobID			as int,
	@intSystemID		as int,
	@intJobRunLogID		as int,
	@intTestMode		as int,
	@intAuditMode		as int,
	@intTrackChanges	as int
)
AS

/******************************************************************
Purpose : This Proc will run job-specific logic for the Whole Foods Waiver file

Inputs  :	@intClientID
			@intJobID
			@intSystemID
			@intJobRunLogID
			@intTestMode
			@intAuditMode
			@intTrackChanges

Returns :   None

Authors :	Larry Huse 2/12/19 - TASK0319378

History:	
Notes:
    
--EXEC DBA.StageToDbo
*******************************************************************/

DECLARE @varMessage VARCHAR(255)
DECLARE @varSPName VARCHAR(100)

DECLARE @varLogMsg  VARCHAR(500)
               
--------------------------------------------------------------------------------------------      
--QC:196010               
Declare @RunDate   DateTime        
declare @BasRunDate datetime
DECLARE @vcRegValue   varchar(255)      
--------------------------------------------------------------------------------------------  

DECLARE @dteCurrentDate DATETIME
DECLARE @dtePayrollBeginDate DATETIME
DECLARE @dtePayrollEndDate DATETIME
declare @dteInitialApprovalDate datetime
declare @dteInitialDateOfDisability datetime

/*
 DECLARE @intClientID  int
 DECLARE @intJobID   int
 DECLARE @intSystemID int
 DECLARE @intJobRunLogID  int
 DECLARE @intTestMode  int
 DECLARE @intAuditMode  int
 DECLARE @intTrackChanges int

 SET  @intClientID  = 22027
 SET  @intJobID    = 1472
 SET  @intSystemID  = 3
 SET  @intJobRunLogID  = -1
 SET  @intTestMode   = 1
 SET  @intAuditMode  = 0
 SET  @intTrackChanges = 1
*/

BEGIN TRY

SET DATEFORMAT MDY

SET @varSPName = object_name(@@procid)
      
/******************************************************************        
 Set job run date      
*******************************************************************/         
Set @varLogMsg = 'Get job run date.'         
        
Exec sp_mapGetDBRegValue @intClientID,         
      @intJobID,         
      'JobRunDate',        
      @vcRegValue OUTPUT        
               
If (@vcRegValue Is Null or IsDate(@vcRegValue) = 0)        
 Begin        
  Set @runDate = Convert (DateTime, convert(varchar(20),getdate(),112))      
 End        
Else        
 Begin        
  Set @runDate = Convert (DateTime, @vcRegValue)      
 end        
        
Set @vcRegValue = Null        

select @varLogMsg = 'Job Run Date ' + convert(varchar(10),@runDate,101)


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg



/******************************************************************        
 Set initial approval date
*******************************************************************/         
Set @varLogMsg = 'Get initial approval date.'         
        
Exec sp_mapGetDBRegValue @intClientID,         
      @intJobID,         
      'InitialApprovalDate',        
      @vcRegValue OUTPUT        
               
If (@vcRegValue Is Null or IsDate(@vcRegValue) = 0)        
 Begin        
  Set @dteInitialApprovalDate = '20190101'
 End        
Else        
 Begin        
  Set @dteInitialApprovalDate = Convert (DateTime, @vcRegValue)      
 end        
        
Set @vcRegValue = Null        

select @varLogMsg = 'Initial Approval Date ' + convert(varchar(10),@dteInitialApprovalDate,101)


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg


/******************************************************************        
 Set initial date of disability date
*******************************************************************/         
Set @varLogMsg = 'Get initial date of disability date.'         
        
Exec sp_mapGetDBRegValue @intClientID,         
      @intJobID,         
      'InitialDateOfDisabilityDate',        
      @vcRegValue OUTPUT        
               
If (@vcRegValue Is Null or IsDate(@vcRegValue) = 0)        
 Begin        
  Set @dteInitialDateOfDisability = '20190101'
 End        
Else        
 Begin        
  Set @dteInitialDateOfDisability = Convert (DateTime, @vcRegValue)      
 end        
        
Set @vcRegValue = Null        

select @varLogMsg = 'Initial Approval Date ' + convert(varchar(10),@dteInitialDateOfDisability,101)


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg


/******************************************************************        
 Set BAS run date      
*******************************************************************/         
Set @varLogMsg = 'Get BAS run date.'         
        
Exec sp_mapGetDBRegValue @intClientID,         
      @intJobID,         
      'BASRunDate',        
      @vcRegValue OUTPUT        
               
If (@vcRegValue Is Null or IsDate(@vcRegValue) = 0)        
 Begin        
  Set @BasRunDate = Convert (DateTime, convert(varchar(20),dateadd(dd,-1,@RunDate),112))      
 End        
Else        
 Begin        
  Set @BasRunDate = Convert (DateTime, @vcRegValue)      
 end        
        
Set @vcRegValue = Null        

select @BasRunDate = dateadd(hh,3,dateadd(ss,-1,dateadd(dd,1,@BasRunDate)))

select @varLogMsg = 'BAS Run Date ' + convert(varchar(10),@BasRunDate,120)


EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

      
--------------------------------------------------------------------------------------------                   
    

--/******************************************************************
--		Create TCS Demo List
--		*******************************************************************/
--		Set @varLogMsg = 'Create TCS Demo List'

--		Select
--			H.EmployeeTaxpayerID,
--			H.EmployeeID,
--			Filler29
--		Into #TmpTCSEmployees
--		From DataIOTCSDemo H
--		Inner join mapEmployers E
--			On	e.mapEmployersId = H.mapClientId
--		Where	H.mapClientID = (Select mapEmployersId From mapJobs mj Where mj.mapJobsID = @intJobID)
--			And H.mapDataChangeDate = (Select Max (mapDataChangeDate) 
--										From DataIOTCSDemo H2 
--										Where H2.mapJobID = H.mapJobId 
--											And H2.EmployeeTaxpayerID = h.EmployeeTaxpayerID
--											and h2.mapjobid != @intJobID)

--		Set @varLogMsg = @varLogMsg + ' - ' + Cast(@@RowCount As VarChar)
--		Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                         



/******************************************************************
  Detail Record Mapping
*******************************************************************/

SET @varLogMsg = 'Detail Record Mapping';

create table #STDClaims
(
	ClaimID	 int,
	DisabilityBeginDate datetime,
	PolicyID varchar(8),
	DivisionID varchar(4),
	DivisionName varchar(255),
	SSN varchar(255),
	NameLast varchar(255),
	NameFirst varchar(255),
	MiddleInitial varchar(255),
	BirthDate datetime,
	HireDate datetime,
	Address1 varchar(255),
	Address2 varchar(255),
	City varchar(255),
	State varchar(255),
	Country varchar(255),
	Zip varchar(255),
	HomePhone varchar(255),
	GenderCode varchar(255),
	Product varchar(255),
	LastWorkDate datetime,
	DisabilityCertifyEndDate datetime,
	BenefitBeginDate datetime,
	BenefitEndDate datetime,
	DisabilityApproveThru datetime,
	ClaimStatus varchar(255),
	StatusReason varchar(255),
	ClosedDate datetime,
	ReOpenDate datetime,
	ReOpenReason varchar(255),
	DateOfDeath datetime,
	Recur varchar(255)
)

create table #LTDClaims
(
	ClaimID	 int,
	DisabilityBeginDate datetime,
	PolicyID varchar(8),
	DivisionID varchar(4),
	DivisionName varchar(255),
	SSN varchar(255),
	NameLast varchar(255),
	NameFirst varchar(255),
	MiddleInitial varchar(255),
	BirthDate datetime,
	HireDate datetime,
	Address1 varchar(255),
	Address2 varchar(255),
	City varchar(255),
	State varchar(255),
	Country varchar(255),
	Zip varchar(255),
	HomePhone varchar(255),
	GenderCode varchar(255),
	Product varchar(255),
	LastWorkDate datetime,
	DisabilityCertifyEndDate datetime,
	BenefitBeginDate datetime,
	BenefitEndDate datetime,
	DisabilityApproveThru datetime,
	ClaimStatus varchar(255),
	StatusReason varchar(255),
	ClosedDate datetime,
	ReOpenDate datetime,
	ReOpenReason varchar(255),
	DateOfDeath datetime,
	Recur varchar(255)
)

create table #AllClaims
(
	ClaimID	 int,
	DisabilityBeginDate datetime,
	PolicyID varchar(8),
	DivisionID varchar(4),
	DivisionName varchar(255),
	SSN varchar(255),
	NameLast varchar(255),
	NameFirst varchar(255),
	MiddleInitial varchar(255),
	BirthDate datetime,
	HireDate datetime,
	Address1 varchar(255),
	Address2 varchar(255),
	City varchar(255),
	State varchar(255),
	Country varchar(255),
	Zip varchar(255),
	HomePhone varchar(255),
	GenderCode varchar(255),
	Product varchar(255),
	LastWorkDate datetime,
	DisabilityCertifyEndDate datetime,
	BenefitBeginDate datetime,
	BenefitEndDate datetime,
	DisabilityApproveThru datetime,
	ClaimStatus varchar(255),
	StatusReason varchar(255),
	ClosedDate datetime,
	ReOpenDate datetime,
	ReOpenReason varchar(255),
	DateOfDeath datetime,
	Recur varchar(255)
)


create table #AllPhoneNumberRecords
(
	ClaimID		int,
	SSN			varchar(20),
	PhoneNumber	varchar(20),
	RowCreateDate datetime
)

insert into #AllPhoneNumberRecords
select CPN.ClaimID,
	REPLACE(CPN.SSN,'-','') as SSN,
	convert(varchar(20),replace(
		replace(
			replace(
				ltrim(rtrim(CPN.AreaCode)) + '-' + ltrim(rtrim(CPN.TelephoneNumber))
					,'(','')
			,')','')
		,'-',''))  as PhoneNumber,
	RowCreateDate
from DataIOClaimPhoneNumbers_232 CPN
where CPN.mapJobID = @intJobID   

create table #PhoneNumbers
(
	ClaimID		int,
	SSN			varchar(20),
	PhoneNumber	varchar(20)
)

insert into #PhoneNumbers
select ClaimID,
	SSN,
	PhoneNumber
from #AllPhoneNumberRecords ph
where exists (select *
				from #AllPhoneNumberRecords ph2
				where ph.ClaimID = ph2.ClaimID
					and ph.SSN = ph2.SSN
					and ph.RowCreateDate = ph2.RowCreateDate
					and ph2.RowCreateDate = (select max(ph3.RowCreateDate)
											from #AllPhoneNumberRecords ph3
											where ph.ClaimID = ph3.ClaimID
												and ph.SSN = ph3.SSN))



insert into #STDClaims
select STD.ClaimID
	,CI.DisabilityBeginDate
	,ia.PolicyID
	,convert(varchar(4),RIGHT(IA.DivisionID,4)) as DivisionID
	,pd.FirstDivisionName + ' ' + pd.SecondDivisionName as DivisionName
	,replace(MEM.SSN,'-','') as SSN
	,mem.NameLast
	,mem.NameFirst
	,left(mem.NameMiddle,1) as MiddleInitial
	,mem.BirthDate
	,ICI.EmployeeHireDate
	,mem.Address1
	,mem.Address2
	,mem.City
	,mem.State
	,convert(varchar(20),
		case
			WHEN mem.State IN ('AB', 'BC', 'MB', 'NL', 'NT', 'NS', 'NU', 'ON', 'PE', 'QC', 'SK', 'YT') THEN 'CA'
			else 'US'
	end) as Country 
	,replace(mem.Zip,'-','') as Zip
	,CPN.PhoneNumber
	,mem.GenderCode
	,convert(varchar(3),'STD') as Product
	,ci.LastWorkDate
	,ci.DisabilityCertifyEndDate
	,convert(datetime,cs.ClaimStatusEffectiveDate) as BenefitBeginDate
	,convert(datetime,'99990101') as BenefitEndDate
	,convert(datetime,'99990101') as DisabilityApproveThru
	,jdc.Field4 as ClaimStatus
	,jdc.Field5 as StatusReason
	,convert(datetime,null) as ClosedDate
	,convert(datetime,null) as ReopenDate
	,convert(varchar(4),null) as ReOpenReason
	,MEM.DeathDate as DateOfDeath,
	convert(bit,
		case
			when CS.claimstatusreasoncode = 'RECUR'
				then 1
			else
				0
		end
	) as Recur
FROM DataIOSTDClaimCoverage_232 STD
	INNER JOIN DataIOClaimStatus_232 CS
		ON STD.ClaimID = CS.ClaimID
		AND STD.mapJobID = CS.mapJobID
		and DATEADD(dd, DATEDIFF(dd, 0, CS.BeginRowDate), 0) <= @BasRunDate
		and CS.EndRowDate >= @BasRunDate
		and CS.ClaimStatusTypeCode != 'MUERR'
		and cs.BeginRowDate > @dteInitialApprovalDate
	Inner Join DataIOClaimantInfo_232 CI  
		On		STD.SubscriberID = CI.SubscriberID  
			and	STD.ClaimID = CI.ClaimID  
			and	STD.mapJobID = CI.mapJobID  
			and	STD.mapDirectionFlag = CI.mapDirectionFlag  
			and DATEADD(dd, DATEDIFF(dd, 0, CI.BeginRowDate), 0) <= @BasRunDate
			and CI.EndRowDate >= @BasRunDate
			and CI.DisabilityBeginDate > @dteInitialDateOfDisability
	Inner Join DataIOInsuredClaimInfo_232 ICI
	 On STD.ClaimID = ICI.ClaimID 
	 And STD.mapJobID = ICI.mapJobID 
	INNER JOIN DataIOMember_232 MEM
		ON STD.MemberID = MEM.MemberID 
		AND STD.mapJobID = MEM.mapJobID
  left join #PhoneNumbers CPN
	on STD.ClaimID = CPN.ClaimID 
		and REPLACE(MEM.SSN,'-','') = CPN.SSN
	inner join dataioindividualagreement_232 ia
		on std.mapjobid = ia.mapjobid
			and std.claimid = ia.claimid
			and mem.subscriberid = ia.subscriberid
	inner join DataIOPolicyDivision_232 pd
		on std.mapJobID = pd.mapJobID
			and ia.PolicyID = pd.PolicyID
			and ia.DivisionID = pd.DivisionID
	inner join mapjobdataconfig jdc
		on std.mapjobid = jdc.mapjobid
			and jdc.mapjobdataconfigdetailid = 3431
			and cs.claimstatuseventCode = jdc.field1
			and CS.ClaimStatusTypeCode = jdc.Field2
			and CS.claimstatusreasoncode = jdc.field3
			and jdc.field5 = 'maxd'
WHERE STD.mapJobID = @intJobID 
	AND STD.mapErrorCode IS NULL
	and DATEADD(dd, DATEDIFF(dd, 0, STD.BeginRowDate), 0) <= @BasRunDate
	and std.EndRowDate >= @BasRunDate

CREATE NONCLUSTERED INDEX ix_STDClaims
ON #STDClaims ([DisabilityBeginDate],[SSN])

;with cte 
as
(
select Ci.ClaimID,
	
	isnull(min(ci.DisabilityCertifyEndDate),ltd.PlanMaximumDurationDate) as DisabilityApproveThru
FROM DataIOLTDClaimCoverage_232 LTD
	INNER JOIN DataIOClaimStatus_232 CS
		ON LTD.ClaimID = CS.ClaimID
		AND LTD.mapJobID = CS.mapJobID
		and DATEADD(dd, DATEDIFF(dd, 0, CS.BeginRowDate), 0) <= @BasRunDate
		and CS.EndRowDate >= @BasRunDate
		and CS.ClaimStatusTypeCode != 'MUERR'
		and cs.BeginRowDate > @dteInitialApprovalDate
	Inner Join DataIOClaimantInfo_232 CI  
		On		LTD.SubscriberID = CI.SubscriberID  
			and	LTD.ClaimID = CI.ClaimID  
			and	LTD.mapJobID = CI.mapJobID  
			and	LTD.mapDirectionFlag = CI.mapDirectionFlag  
			and DATEADD(dd, DATEDIFF(dd, 0, CI.BeginRowDate), 0) <= @BasRunDate
			and CI.EndRowDate >= @BasRunDate
			and CI.DisabilityBeginDate > @dteInitialDateOfDisability
	Inner Join DataIOInsuredClaimInfo_232 ICI
	 On LTD.ClaimID = ICI.ClaimID 
	 And LTD.mapJobID = ICI.mapJobID 
	INNER JOIN DataIOMember_232 MEM
		ON LTD.MemberID = MEM.MemberID 
		AND LTD.mapJobID = MEM.mapJobID
  left join #PhoneNumbers CPN
	on LTD.ClaimID = CPN.ClaimID 
		and REPLACE(MEM.SSN,'-','') = CPN.SSN
	left join #STDClaims std
			on CI.DisabilityBeginDate = STD.DisabilityBeginDate
			and MEM.SSN = STD.SSN
WHERE LTD.mapJobID = @intJobID 
	AND LTD.mapErrorCode IS NULL
		and DATEADD(dd, DATEDIFF(dd, 0, LTD.BeginRowDate), 0) <= @BasRunDate
		and LTD.EndRowDate >= @BasRunDate
group by ci.claimid, ltd.PlanMaximumDurationDate
)

insert into #LTDClaims
select LTD.ClaimID
	,CI.DisabilityBeginDate
	,ia.PolicyID
	,convert(varchar(4),RIGHT(IA.DivisionID,4)) as DivisionID
	,pd.FirstDivisionName + ' ' + pd.SecondDivisionName as DivisionName
	,replace(MEM.SSN,'-','') as SSN
	,mem.NameLast
	,mem.NameFirst
	,left(mem.NameMiddle,1) as MiddleInitial
	,mem.BirthDate
	,ICI.EmployeeHireDate
	,mem.Address1
	,mem.Address2
	,mem.City
	,mem.State
	,convert(varchar(20),
		case
			WHEN mem.State IN ('AB', 'BC', 'MB', 'NL', 'NT', 'NS', 'NU', 'ON', 'PE', 'QC', 'SK', 'YT') THEN 'CA'
			else 'US'
	end) as Country 
	,replace(mem.Zip,'-','') as Zip
	,CPN.PhoneNumber
	,mem.GenderCode
	,convert(varchar(3),'LTD') as Product
	,ci.LastWorkDate
	,ci.DisabilityCertifyEndDate
	,ISNULL(DATEADD(DAY,1,LTD.UserEliminationPeriodEndDate),DATEADD(DAY,1,LTD.PlanEliminationPeriodEndDate)) as BenefitBeginDate
	,convert(datetime,IsNull (LTD.UserMaximumDurationDate, LTD.PlanMaximumDurationDate) ) as BenefitEndDate
	,convert(datetime,
						case
							when CS.ClaimStatusTypeCode = 'DENIAL'
								then null
							when jdc.Field4 = 'CL'
								then dateadd(dd,-1,CS.ClaimStatusEffectiveDate)
							else
								cte.DisabilityApproveThru
						end) as DisabilityApproveThru
	,jdc.Field4 as ClaimStatus
	,jdc.Field5 as StatusReason
	,case
			when jdc.Field4 = 'CL'
				then CS.ClaimStatusEffectiveDate
		end	as ClosedDate
	,case
			when jdc.Field4 like 'RO%' 
				then CS.ClaimStatusEffectiveDate
		end	as ReopenDate
	,convert(varchar(4),
		case
			when jdc.Field4 like 'RO%' 
				then jdc.Field5
		end)	as ReopenReason
	,MEM.DeathDate as DateOfDeath,
	convert(bit,
		case
			when CS.claimstatusreasoncode = 'RECUR'
				then 1
			else
				0
		end
	) as Recur
FROM DataIOLTDClaimCoverage_232 LTD
	INNER JOIN DataIOClaimStatus_232 CS
		ON LTD.ClaimID = CS.ClaimID
		AND LTD.mapJobID = CS.mapJobID
		and DATEADD(dd, DATEDIFF(dd, 0, CS.BeginRowDate), 0) <= @BasRunDate
		and CS.EndRowDate >= @BasRunDate
		and CS.ClaimStatusTypeCode != 'MUERR'
		and cs.BeginRowDate > @dteInitialApprovalDate
	Inner Join DataIOClaimantInfo_232 CI  
		On		LTD.SubscriberID = CI.SubscriberID  
			and	LTD.ClaimID = CI.ClaimID  
			and	LTD.mapJobID = CI.mapJobID  
			and	LTD.mapDirectionFlag = CI.mapDirectionFlag  
			and DATEADD(dd, DATEDIFF(dd, 0, CI.BeginRowDate), 0) <= @BasRunDate
			and CI.EndRowDate >= @BasRunDate
			and CI.DisabilityBeginDate > @dteInitialDateOfDisability
	Inner Join DataIOInsuredClaimInfo_232 ICI
	 On LTD.ClaimID = ICI.ClaimID 
	 And LTD.mapJobID = ICI.mapJobID 
	INNER JOIN DataIOMember_232 MEM
		ON LTD.MemberID = MEM.MemberID 
		AND LTD.mapJobID = MEM.mapJobID
  left join #PhoneNumbers CPN
	on LTD.ClaimID = CPN.ClaimID 
		and REPLACE(MEM.SSN,'-','') = CPN.SSN
	inner join dataioindividualagreement_232 ia
		on ltd.mapjobid = ia.mapjobid
			and ltd.claimid = ia.claimid
			and mem.subscriberid = ia.subscriberid
			and not (ia.policyid = '00426958' and convert(varchar(4),RIGHT(IA.DivisionID,4)) = '0040')
	inner join DataIOPolicyDivision_232 pd
		on ltd.mapJobID = pd.mapJobID
			and ia.PolicyID = pd.PolicyID
			and ia.DivisionID = pd.DivisionID
	left join mapjobdataconfig jdc
		on LTD.mapjobid = jdc.mapjobid
			and jdc.mapjobdataconfigdetailid = 3431
			and cs.claimstatuseventCode = jdc.field1
			and CS.ClaimStatusTypeCode = jdc.Field2
			and CS.claimstatusreasoncode = jdc.field3
	left join #STDClaims std
			on CI.DisabilityBeginDate = STD.DisabilityBeginDate
			and MEM.SSN = STD.SSN
	inner join cte
		on LTD.ClaimID = cte.ClaimID
WHERE LTD.mapJobID = @intJobID 
	AND LTD.mapErrorCode IS NULL
		and DATEADD(dd, DATEDIFF(dd, 0, LTD.BeginRowDate), 0) <= @BasRunDate
		and LTD.EndRowDate >= @BasRunDate


insert into #AllClaims
select *
from #LTDClaims

union

select * 
from #STDClaims
where not exists (select *
				from #LTDClaims
				where #STDClaims.DisabilityBeginDate = #LTDClaims.DisabilityBeginDate
					and #STDClaims.SSN = #LTDClaims.SSN)


INSERT INTO  DataIOGeneric_232
(
 mapJobID,
 mapJobRunLogID,
 mapDirectionFlag,
 mapSystemID,
 mapClientID,
 mapRecordType,
 KeyField1,
 KeyField2,
 KeyField3,
 Field1,
 Field2,
 Field3,
 Field4)
select @intJobID,					-- mapJobID
 @intJobRunLogID,			-- mapJobRunLogID
 0,							-- mapDirectionFlag
 @intSystemID,				-- mapSystemID
 @intClientID,				-- mapClientID
 'H',						-- mapRecordType
 'H',
 'H',
 'H',
 convert(varchar(10),@runDate,101), -- FileCreationDate
 'PartnersHealth_UNUM',
 'D',
 'MetLife Coordinated Waiver of Premium File'


INSERT INTO  DataIOGeneric_232
(
 mapJobID,
 mapJobRunLogID,
 mapDirectionFlag,
 mapSystemID,
 mapClientID,
 mapRecordType,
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
Field10,
Field11,
Field12,
Field13,
Field14,
Field15,
Field16,
Field17,
Field18,
Field19,
Field20,
Field21,
Field22,
Field23,
Field24,
Field25,
Field26,
Field27,
Field28,
Field29,
Field30,
Field31,
Field32
)
select @intJobID,					-- mapJobID
 @intJobRunLogID,			-- mapJobRunLogID
 0,							-- mapDirectionFlag
 @intSystemID,				-- mapSystemID
 @intClientID,				-- mapClientID
 'A',						-- mapRecordType
 #AllClaims.ClaimID,
 #AllClaims.ClaimID,
 #AllClaims.ClaimID,
 #AllClaims.ClaimID,
 convert(varchar(10),#AllClaims.DisabilityBeginDate,101),
 right(replicate('0',10) + #AllClaims.PolicyID,10),
 #AllClaims.DivisionID,
 #AllClaims.DivisionName,
 #AllClaims.SSN,
 dbo.fn_StripCharacters(#AllClaims.NameLast,'^a-z^0-9 ',' '),
 dbo.fn_StripCharacters(#AllClaims.NameFirst,'^a-z^0-9 ',' '),
 dbo.fn_StripCharacters(#AllClaims.MiddleInitial,'^a-z^0-9 ',' '),
 convert(varchar(10),#AllClaims.BirthDate,101),
 convert(varchar(10),#AllClaims.HireDate,101),
 dbo.fn_StripCharacters(#AllClaims.Address1,'^a-z^0-9 ',' '),
 dbo.fn_StripCharacters(#AllClaims.Address2,'^a-z^0-9 ',' '),
 #AllClaims.City,
 #AllClaims.State,
 #AllClaims.Country,
 #AllClaims.Zip,
 #AllClaims.HomePhone,
 #AllClaims.GenderCode,
 #AllClaims.Product,
 convert(varchar(10),#AllClaims.LastWorkDate,101),
 convert(varchar(10),#AllClaims.DisabilityCertifyEndDate,101),
 convert(varchar(10),#AllClaims.BenefitBeginDate,101),
 convert(varchar(10),#AllClaims.BenefitEndDate,101),
 convert(varchar(10),#AllClaims.DisabilityApproveThru,101),
 #AllClaims.ClaimStatus,
 #AllClaims.StatusReason,
 convert(varchar(10),#AllClaims.ClosedDate,101),
 convert(varchar(10),#AllClaims.ReopenDate,101),
 #AllClaims.ReopenReason,
 convert(varchar(10),#AllClaims.DateOfDeath,101),
 #AllClaims.Recur
from #AllClaims 
where NOT EXISTS (Select TOP 1 * 
		FROM DataIOClaimStatus_232 
		WHERE ClaimStatusTypeCode='DENIAL' 
		AND ClaimId = #AllClaims.ClaimID 
		and mapJobID = @intJobID
		AND BeginRowDate  <= @BasRunDate  )     
and ((#AllClaims.ClaimStatus in ('CL','RO','AP') and #AllClaims.Product = 'LTD')
	or #AllClaims.Product = 'STD')



END TRY

BEGIN CATCH

   --Get the SP Name
   SELECT @varSPName = object_name(@@procid)

   -- Store the Error Message in the var
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)

   --This will Raise the Error with the SP Name :: Error Message Set Above
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

   /*************************************************************************
    Log Error and Conclude Job Logging to mapDataProcessorMonitor
   *************************************************************************/
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0

   RAISERROR(@varMessage, 16, 1)

END CATCH

GO

EXEC DBA.StageToDBO

GO