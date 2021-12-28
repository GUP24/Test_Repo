create PROCEDURE stage.sp_CustomTrackChange_PartnersHealthcareWaiver_232
	(  
		@intClientID  		as int,   
		@intJobID    		as int, 
		@intLogLoadID  		as int,  
		@intTestMode  		as int,  
		@intAuditMode  		as int,  
		@intTrackChanges	as int  
	)  

AS

/******************************************************************
Purpose :	This proc will map extracted data for Partners Healthcare
Inputs  :   ClientID
			JobID
			LoadLogID
			TestMode
			AuditMode
			TrackChanges
		
Returns :   None

Authors	:	Larry Huse			2/27/19 - TASK0319378

History	:	

Notes	:

*******************************************************************/

DECLARE	@intError				int
DECLARE	@varMessage				varchar(255)
DECLARE	@varSPName				varchar(50)

DECLARE @varStoredProc			varchar(200)
DECLARE @varLogMsg				varchar(200)


SET NOCOUNT ON

SET @varStoredProc = object_name(@@procid)

create table #ArchiveAllClaims
(
	mapJobRunLogID int,
	mapSystemID int,
	mapActionCode varchar(10),
	ClaimID	 int,
	DisabilityBeginDate datetime,
	PolicyID varchar(10),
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
	mapJobRunLogID int,
	mapSystemID int,
	mapActionCode varchar(10),
	ClaimID	 int,
	DisabilityBeginDate datetime,
	PolicyID varchar(10),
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

insert into #ArchiveAllClaims
select mapJobRunLogID,
mapSystemID,
mapActionCode,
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
from ArchiveDataIOGeneric_232
where mapJobID = @intJobID
and maprecordtype = 'a'

delete
from #AllClaims
where ClaimStatus = 'CL'
and exists (select *
			from #ArchiveAllClaims
			where #AllClaims.ClaimID = #ArchiveAllClaims.ClaimID
				and #AllClaims.ClaimStatus = #ArchiveAllClaims.ClaimStatus)

insert into #AllClaims
select mapJobRunLogID,
mapSystemID,
mapActionCode,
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
from DataIOGeneric_232
where mapJobID = @intJobID
and maprecordtype = 'a'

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
Field39,
Field40,
Field41
)
select distinct @intJobID,					-- mapJobID
 mapJobRunLogID,			-- mapJobRunLogID
 0,							-- mapDirectionFlag
 mapSystemID,				-- mapSystemID
 @intClientID,				-- mapClientID
 'D',						-- mapRecordType
 #AllClaims.ClaimID,
 #AllClaims.ClaimID,
 #AllClaims.ClaimID,
 '00000109909',
 'PartnersHealthcare_UNUM',
 #AllClaims.PolicyID,
 #AllClaims.DivisionID,
 #AllClaims.DivisionName,
 '000001',
 'default',
 #AllClaims.SSN,
 #AllClaims.NameLast,
 #AllClaims.NameFirst,
 #AllClaims.MiddleInitial,
 #AllClaims.ClaimID,
 convert(varchar(10),#AllClaims.BirthDate,101),
 convert(varchar(10),#AllClaims.HireDate,101), 
 #AllClaims.Address1,
 #AllClaims.Address2,
 #AllClaims.City,
 #AllClaims.State,
 #AllClaims.Country,
 #AllClaims.Zip,
 #AllClaims.HomePhone,
 #AllClaims.GenderCode,
 'U',
 #AllClaims.Product,
 'No',
 #AllClaims.ClaimID,
 convert(varchar(10),#AllClaims.LastWorkDate,101),
 convert(varchar(10),#AllClaims.DisabilityBeginDate,101),
 convert(varchar(10),#AllClaims.DisabilityCertifyEndDate,101),
 #AllClaims.ClaimStatus,
 #AllClaims.StatusReason,
 convert(varchar(10),#AllClaims.ClosedDate,101)

from #AllClaims 
where recur = 1
and mapActionCode = 'N'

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
Field31,
Field32,
Field33,
Field34,
Field35,
Field36,
Field37,
Field38,
Field39,
Field40,
Field41,
Field44
)
select distinct @intJobID,					-- mapJobID
 mapJobRunLogID,			-- mapJobRunLogID
 0,							-- mapDirectionFlag
 mapSystemID,				-- mapSystemID
 @intClientID,				-- mapClientID
 'D',						-- mapRecordType
 #AllClaims.ClaimID,
 #AllClaims.ClaimID,
 #AllClaims.ClaimID,
 '00000109909',
 'PartnersHealthcare_UNUM',
 #AllClaims.PolicyID,
 #AllClaims.DivisionID,
 #AllClaims.DivisionName,
 '000001',
 'default',
 #AllClaims.SSN,
 #AllClaims.NameLast,
 #AllClaims.NameFirst,
 #AllClaims.MiddleInitial,
 #AllClaims.ClaimID,
 convert(varchar(10),#AllClaims.BirthDate,101),
 convert(varchar(10),#AllClaims.HireDate,101), 
 #AllClaims.Address1,
 #AllClaims.Address2,
 #AllClaims.City,
 #AllClaims.State,
 #AllClaims.Country,
 #AllClaims.Zip,
 #AllClaims.HomePhone,
 #AllClaims.GenderCode,
 'U',
 #AllClaims.Product,
 'Yes',
 #AllClaims.ClaimStatus,
 convert(varchar(10),#AllClaims.LastWorkDate,101),
 convert(varchar(10),#AllClaims.DisabilityBeginDate,101),
 '78099',
 '09',
 convert(varchar(10),#AllClaims.BenefitBeginDate,101),
 convert(varchar(10),#AllClaims.BenefitEndDate,101),
 convert(varchar(10),#AllClaims.DisabilityApproveThru,101),
 #AllClaims.ClaimStatus,
 #AllClaims.StatusReason,
 convert(varchar(10),#AllClaims.ClosedDate,101),
 convert(varchar(10),#AllClaims.DateOfDeath,101)

from #AllClaims 
where recur = 0
and mapActionCode = 'N'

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
Field32,
Field36,
Field37,
Field38,
Field39,
Field40,
Field41,
Field42,
Field43,
Field44
)
select distinct @intJobID,					-- mapJobID
 #AllClaims.mapJobRunLogID,			-- mapJobRunLogID
 0,							-- mapDirectionFlag
 #AllClaims.mapSystemID,				-- mapSystemID
 @intClientID,				-- mapClientID
 'D',						-- mapRecordType
 #AllClaims.ClaimID,
 #AllClaims.ClaimID,
 #AllClaims.ClaimID,
 '00000109909',
 'PartnersHealthcare_UNUM',
 #AllClaims.PolicyID,
 #AllClaims.DivisionID,
 #AllClaims.DivisionName,
 '000001',
 'default',
 #AllClaims.SSN,
 #AllClaims.NameLast,
 #AllClaims.NameFirst,
 #AllClaims.MiddleInitial,
 #AllClaims.ClaimID,
 convert(varchar(10),#AllClaims.BirthDate,101),
 convert(varchar(10),#AllClaims.HireDate,101), 
 #AllClaims.Address1,
 #AllClaims.Address2,
 #AllClaims.City,
 #AllClaims.State,
 #AllClaims.Country,
 #AllClaims.Zip,
 #AllClaims.HomePhone,
 #AllClaims.GenderCode,
 'U',
 #AllClaims.Product,
 case
	when isnull(#AllClaims.LastWorkDate,'99991231') != isnull(#ArchiveAllClaims.LastWorkDate,'99991231')
		then convert(varchar(10),#AllClaims.LastWorkDate,101)
end as LastWorkDate,
 case
	when isnull(#AllClaims.BenefitBeginDate,'99991231') != isnull(#ArchiveAllClaims.BenefitBeginDate,'99991231')
		then convert(varchar(10),#AllClaims.BenefitBeginDate,101)
end as BenefitBeginDate,
 case
	when isnull(#AllClaims.BenefitEndDate,'99991231') != isnull(#ArchiveAllClaims.BenefitEndDate,'99991231')
		then convert(varchar(10),#AllClaims.BenefitEndDate,101)
end as BenefitEndDate,
 case
	when isnull(#AllClaims.DisabilityApproveThru,'99991231') != isnull(#ArchiveAllClaims.DisabilityApproveThru,'99991231')
		then convert(varchar(10),#AllClaims.DisabilityApproveThru,101)
end as DisabilityApproveThru,

#AllClaims.ClaimStatus,
 #AllClaims.StatusReason,
 convert(varchar(10),#AllClaims.ClosedDate,101),
 convert(varchar(10),#AllClaims.ReopenDate,101),
 #AllClaims.ReopenReason,
 convert(varchar(10),#AllClaims.DateOfDeath,101)

from #AllClaims 
	inner join #ArchiveAllClaims
		on #AllClaims.ClaimID = #ArchiveAllClaims.ClaimID
where #AllClaims.recur = 0
and #AllClaims.mapActionCode = 'c'

declare @RecordCount int

select @RecordCount =  count(*)
from #AllClaims
 where (mapActionCode = 'n' 
	or (mapActionCode = 'c' and recur = 0))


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
 Field1)
select  @intJobID,					-- mapJobID
 @intLogLoadID,			-- mapJobRunLogID
 0,							-- mapDirectionFlag
 0,				-- mapSystemID
 @intClientID,				-- mapClientID
 'T',						-- mapRecordType
 'T',
 'T',
 'T',
 right(replicate('0',7) + convert(varchar(7),@RecordCount),7)


IF @@ERROR != 0 
	BEGIN
		SET		@intError = 10
		GOTO 	ERRORHANDLER
	END

select @varLogMsg = @varLogMsg + ' ' + convert(varchar(6),@@rowcount) + ' rows updated.'


EXEC sp_dp_LogDataProcessorState @intJobID, @intLogLoadID, 0, @varStoredProc, @varLogMsg

drop table #AllClaims
drop table #ArchiveAllClaims

RETURN



ERRORHANDLER:
	--Get the SP Name
	SELECT	@varSPName = object_name(@@PROCID)

	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'
			END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN


go
dba.stagetodbo
go
