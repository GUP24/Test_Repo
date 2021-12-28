create procedure stage.sp_DATAOUT_Mary_Kay_C03_ESO 
							(	
							@intEmployersID 	as int, 
							@intJobsID 		as int,
							@intFileLoadLogID	as int
							)

AS

/******************************************************************

History:	Nathan Johnson		10/18/2004	Created
												
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

/*
	DECLARE @intEmployersID		int
	DECLARE	@intJobsID 			int
	DECLARE	@intFileLoadLogID	int
	SET @intEmployersID 		= 65
	SET @intJobsID 				= 543
	SET @intFileLoadLogID		= -1
*/


declare @vAwardProductID varchar(2),
	@vOptionalProductID varchar(2)

select  @vAwardProductID = '13',
	@vOptionalProductID = '14'

-- Stamp in the Persons's data
Insert into DataOutMaryKayC03UnumESO 
	([mapEmployersID],
	[mapJobsID],
	[mapFileLoadLogID],
	[PersonsID],
	[SubscriberMapperID],
	[IsSubscriber],
	[PersonsMapperID],
	[MapperID],
	[PolicyNumber],
	[Division],
	[ServiceIndicator],
	[EventIndicator],
	[EESSN],
	[EESSNType],
	[EEID],
	[EEFirstName],
	[EEMiddleInitial],
	[EELastName],
	[EEStreet1],
	[EEStreet2],
	[EECity],
	[EEState],
	[EEZip],
	[EECountry],
	[EEEmail],
	[EEGender],
	[ProductBAFFCode]
	) 
	select 
		@intEmployersID,		--[mapEmployersID]
		@intJobsID,			--[mapJobsID]
		@intFileLoadLogID,		--[mapFileLoadLogID]
		P.PersonsID,			--[PersonsID]
		P.MapperID,			--[SubscriberMapperID]
		1,				--[IsSubscriber]
		P.MapperID,			--[PersonsMapperID]
		P.MapperID,			--[MapperID]
		'00596321',			--[PolicyNumber]
		'0001', 			--[Division]
		'BFY',				--[ServiceIndicator]
		case OFV.EmployerKey
			when 'E' then 'A' 
			when 'S' then 'O' 	--[EventIndicator]
			else null end,		
		replace(P.SSN, '-', ''),	--[EESSN]
		'SSN',				--[EESSNType]
		P.EmployerKey,			--[EEID]
		upper(P.FirstName),		--[EEFirstName]
		LEFT(P.MiddleName, 1),		--[EEMiddleInitial]
		upper(P.LastName),		--[EELastName]
		upper(P.Address),		--[EEStreet1]
		upper(P.Address2),		--[EEStreet2]
		upper(P.City),			--[EECity]
		upper(P.State),			--[EEState]
		P.Zip,				--[EEZip]
		case 	when isnull(P.State, '') = 'FC' 
			then isnull(P.Country, '')
			when isnull(P.State, '') in ('AB', 'BC', 'MB', 'NB', 'NL', 
					'NT', 'NS', 'NU', 'ON', 'PE', 'QC', 'SK', 'YT')		
			then 'CANADA' 
			else 'USA' end,		--[EECountry]
		upper(P.Email),			--[EEEmail]
		case P.eeGenderID 
			when 1 then 'M' 
			when 2 then 'F' 	--[EEGender]
			else null end,
		PROD.EmployerKey		--[ProductBAFFCode]		

	from	Persons50 P
	join 	PersonCoverage50 PC
		on	P.mapJobsID = PC.mapJobsID
		and	P.PersonsID = PC.PersonsID
	join 	camProducts PROD
		on	P.EmployersID = PROD.EmployersID
		and	PC.ProductsID = PROD.ProductsID
	join 	camOptions O
		on	P.EmployersID = O.EmployersID
		and	PC.OptionsID = O.OptionsID
	join 	PersonOrgValue50 ORG 
		on	P.mapJobsID = ORG.mapJobsID
		and	P.PersonsID = ORG.PersonsID	
	join 	camOrgFieldsValues31 OFV
		on ORG.EmployersID = OFV.EmployersID 
		and ORG.OrgField1ID = OFV.OrgFieldID
	join 	camClasses CLASS
		on	CLASS.EmployersID = P.EmployersID
		and	CLASS.eeClassID	= P.eeClassID
	where 	P.mapJobsID = @intJobsID
	and	PROD.EmployerKey = @vAwardProductID
	and	O.EmployerKey not in ('98', '99')
	and	PC.CoverageEndDate is NULL
	and	CLASS.[EmployerKey] != '6'
	order by P.SSN
	

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 1
		GOTO 	ERRORHANDLER
	END




/*** Update the table with Person's Volume amounts ***/
-- Update the Person's Volume for EE Basic Life (Product '13')
update 	DO
set	EEBasicLifeVolume = floor(PC.Volume)
from 	DataOutMaryKayC03UnumESO DO
join 	Persons50 P
	on	DO.mapJobsID = P.mapJobsID
	and	DO.MapperID = P.MapperID
join 	PersonCoverage50 PC
	on	P.mapJobsID = PC.mapJobsID
	and	P.PersonsID = PC.PersonsID
join 	camProducts PROD
	on	P.EmployersID = PROD.EmployersID
	and	PC.ProductsID = PROD.ProductsID
where 	PROD.EmployerKey = '13'

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 2
		GOTO 	ERRORHANDLER
	END


-- Update the Person's Volume for EE Voluntary Life (Product '14')
update 	DO
set	EEVoluntaryLifeVolume= floor(PC.Volume)
from 	DataOutMaryKayC03UnumESO DO
join 	Persons50 P
	on	DO.mapJobsID = P.mapJobsID
	and	DO.MapperID = P.MapperID
join 	PersonCoverage50 PC
	on	P.mapJobsID = PC.mapJobsID
	and	P.PersonsID = PC.PersonsID
join 	camProducts PROD
	on	P.EmployersID = PROD.EmployersID
	and	PC.ProductsID = PROD.ProductsID
where 	PROD.EmployerKey = '14'

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 2
		GOTO 	ERRORHANDLER
	END


-- Update the Person's Volume for Spouse Life (Product '16')
update 	DO
set	SPLifeVolume= floor(PC.Volume)
from 	DataOutMaryKayC03UnumESO DO
join 	Persons50 P
	on	DO.mapJobsID = P.mapJobsID
	and	DO.MapperID = P.MapperID
join 	PersonCoverage50 PC
	on	P.mapJobsID = PC.mapJobsID
	and	P.PersonsID = PC.PersonsID
join 	camProducts PROD
	on	P.EmployersID = PROD.EmployersID
	and	PC.ProductsID = PROD.ProductsID
where 	PROD.EmployerKey = '16'

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 2
		GOTO 	ERRORHANDLER
	END


-- Update the Person's Volume for Child Life (Product '18')
update 	DO
set	CHLifeVolume= floor(PC.Volume)
from 	DataOutMaryKayC03UnumESO DO
join 	Persons50 P
	on	DO.mapJobsID = P.mapJobsID
	and	DO.MapperID = P.MapperID
join 	PersonCoverage50 PC
	on	P.mapJobsID = PC.mapJobsID
	and	P.PersonsID = PC.PersonsID
join 	camProducts PROD
	on	P.EmployersID = PROD.EmployersID
	and	PC.ProductsID = PROD.ProductsID
where 	PROD.EmployerKey = '18' 

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 2
		GOTO 	ERRORHANDLER
	END



/*** Stamp in the Dependents' (Beneficiaries') data. ***/
-- Create table to hold the values we need.
create table #Beneficiaries (
	PersonsID int,
	ProductCode varchar(2),
	IsPrimary tinyint,
	DependentsID int,
	DepName varchar(200),
	DepRelation varchar(20),
	Percentage numeric,
	DepSSN varchar(12),
	SortOrder int
)

-- Fill the temp table.
insert into #Beneficiaries
	select 	P.PersonsID, PROD.EmployerKey, BCP.IsPrimary, D.DependentsID,
		ltrim(upper(isnull(D.FirstName, '') + ' ' + isnull(left(D.MiddleName, 1) + ' ', '') + isnull(D.LastName, ''))),
		upper(left(REL.RelationshipName, 20)),
		BCP.Percentage, replace(D.SSN, '-', ''), null
	from	Persons50 P
	join	Dependents50 D 
		on	P.mapJobsID = D.mapJobsID
		and 	P.PersonsID = D.PersonsID
	join 	PersonCoverage50 PC
		on	P.mapJobsID = PC.mapJobsID
		and	P.PersonsID = PC.PersonsID
	join 	camProducts PROD
		on	P.EmployersID = PROD.EmployersID
		and	PC.ProductsID = PROD.ProductsID
	join 	camOptions O
		on	P.EmployersID = O.EmployersID
		and	PC.OptionsID = O.OptionsID
	join	BeneficiaryCoveragePercents50 BCP
		on	P.mapJobsID = BCP.mapJobsID
		and	PC.ProductsID = BCP.ProductsID
		and 	D.DependentsID = BCP.DependentsID
	join 	camEmployerDependentRelation REL
		on 	P.EmployersID = REL.EmployersID
		and	D.eeDependentRelationID = REL.eeDependentRelationID
	where 	P.mapJobsID = @intJobsID
	and	PROD.EmployerKey in (@vAwardProductID, @vOptionalProductID)
	and	O.EmployerKey not in ('98', '99')

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 3
		GOTO 	ERRORHANDLER
	END

-- Loop through records and set the Sort Order
-- (we want to stamp them in ordered by BCP.Percentage descendingly).
declare @i int
set @i = 1
while @i <=10
begin
	update 	t
	set 	SortOrder = @i
	--select t.* 
	from #Beneficiaries t
	join (
		select t.PersonsID, t.ProductCode, t.IsPrimary, a.MaxPercentage, 'MinDependentsID' = min(t.DependentsID)
		from #Beneficiaries t
		join (
			select PersonsID, ProductCode, IsPrimary, 'MaxPercentage' = max(Percentage)
			from #Beneficiaries
			where SortOrder is null
			group by  PersonsID, ProductCode, IsPrimary
		) a 
			on t.PersonsID = a.PersonsID 
			and t.ProductCode = a.ProductCode
		where 	t.Percentage = a.MaxPercentage
		and 	t.SortOrder is null
		group by t.PersonsID, t.ProductCode, t.IsPrimary, a.MaxPercentage
		--	order by 1,2
	) b
		on t.PersonsID = b.PersonsID
		and t.ProductCode = b.ProductCode
		and t.Percentage = b.MaxPercentage
		and t.DependentsID = b.MinDependentsID
	set @i = @i +1
end

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 4
		GOTO 	ERRORHANDLER
	END


-- Stamp Beneficiary Info for Award Product ('13'), Primary Beneficiaries (IsPrimary=0)
update	DO
set	
	MiscField1= t1.DepName,				--Award Primary Ben 1
	MiscField2= t2.DepName,				--Award Primary Ben 2
	MiscField3= t3.DepName,				--Award Primary Ben 3
	MiscField4= t4.DepName,				--Award Primary Ben 4
	MiscField5= t5.DepName,				--Award Primary Ben 5
	MiscField6= t6.DepName,				--Award Primary Ben 6
	MiscField7= t7.DepName,				--Award Primary Ben 7
	MiscField8= t8.DepName,				--Award Primary Ben 8
	MiscField9= t9.DepName,				--Award Primary Ben 9
	MiscField10= t10.DepName,			--Award Primary Ben 10
	MiscField41= t1.DepRelation,			--Award Primary Rel to ISD1
	MiscField42= t2.DepRelation,			--Award Primary Rel to ISD2
	MiscField43= t3.DepRelation,			--Award Primary Rel to ISD3
	MiscField44= t4.DepRelation,			--Award Primary Rel to ISD4
	MiscField45= t5.DepRelation,			--Award Primary Rel to ISD5
	MiscField46= t6.DepRelation,			--Award Primary Rel to ISD6
	MiscField47= t7.DepRelation,			--Award Primary Rel to ISD7
	MiscField48= t8.DepRelation,			--Award Primary Rel to ISD8
	MiscField49= t9.DepRelation,			--Award Primary Rel to ISD9
	MiscField50= t10.DepRelation,			--Award Primary Rel to ISD10
	MiscField81= t1.Percentage,			--Award Primary % 1
	MiscField82= t2.Percentage,			--Award Primary % 2
	MiscField83= t3.Percentage,			--Award Primary % 3
	MiscField84= t4.Percentage,			--Award Primary % 4
	MiscField85= t5.Percentage,			--Award Primary % 5
	MiscField86= t6.Percentage,			--Award Primary % 6
	MiscField87= t7.Percentage,			--Award Primary % 7
	MiscField88= t8.Percentage,			--Award Primary % 8
	MiscField89= t9.Percentage,			--Award Primary % 9
	MiscField90= t10.Percentage,			--Award Primary % 10
	MiscField121= t1.DepSSN,			--Award Primary Ben SSN1 (no dashes)
	MiscField122= t2.DepSSN,			--Award Primary Ben SSN2
	MiscField123= t3.DepSSN,			--Award Primary Ben SSN3
	MiscField124= t4.DepSSN,			--Award Primary Ben SSN4
	MiscField125= t5.DepSSN,			--Award Primary Ben SSN5
	MiscField126= t6.DepSSN,			--Award Primary Ben SSN6
	MiscField127= t7.DepSSN,			--Award Primary Ben SSN7
	MiscField128= t8.DepSSN,			--Award Primary Ben SSN8
	MiscField129= t9.DepSSN,			--Award Primary Ben SSN9
	MiscField130= t10.DepSSN			--Award Primary Ben SSN10
from 	DataOutMaryKayC03UnumESO DO
left outer join #Beneficiaries t1
			on DO.PersonsID = t1.PersonsID
			and t1.ProductCode = @vAwardProductID
			and t1.IsPrimary = 0
			and t1.SortOrder = 1
left outer join #Beneficiaries t2
			on DO.PersonsID = t2.PersonsID
			and t2.ProductCode = @vAwardProductID
			and t2.IsPrimary = 0
			and t2.SortOrder = 2
left outer join #Beneficiaries t3
			on DO.PersonsID = t3.PersonsID
			and t3.ProductCode = @vAwardProductID
			and t3.IsPrimary = 0
			and t3.SortOrder = 3
left outer join #Beneficiaries t4
			on DO.PersonsID = t4.PersonsID
			and t4.ProductCode = @vAwardProductID
			and t4.IsPrimary = 0
			and t4.SortOrder = 4
left outer join #Beneficiaries t5
			on DO.PersonsID = t5.PersonsID
			and t5.ProductCode = @vAwardProductID
			and t5.IsPrimary = 0
			and t5.SortOrder = 5
left outer join #Beneficiaries t6
			on DO.PersonsID = t6.PersonsID
			and t6.ProductCode = @vAwardProductID
			and t6.IsPrimary = 0
			and t6.SortOrder = 6
left outer join #Beneficiaries t7
			on DO.PersonsID = t7.PersonsID
			and t7.ProductCode = @vAwardProductID
			and t7.IsPrimary = 0
			and t7.SortOrder = 7
left outer join #Beneficiaries t8
			on DO.PersonsID = t8.PersonsID
			and t8.ProductCode = @vAwardProductID
			and t8.IsPrimary = 0
			and t8.SortOrder = 8
left outer join #Beneficiaries t9
			on DO.PersonsID = t9.PersonsID
			and t9.ProductCode = @vAwardProductID
			and t9.IsPrimary = 0
			and t9.SortOrder = 9
left outer join #Beneficiaries t10
			on DO.PersonsID = t10.PersonsID
			and t10.ProductCode = @vAwardProductID
			and t10.IsPrimary = 0
			and t10.SortOrder = 10
--where 	DO.ProductBAFFCode = @vAwardProductID

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 5
		GOTO 	ERRORHANDLER
	END


-- Stamp Beneficiary Info for Award Product ('13'), Contingent Beneficiaries (IsPrimary=1)
update	DO
set	
	MiscField11= t1.DepName,			--Award Contingent Ben 1
	MiscField12= t2.DepName,			--Award Contingent Ben 2
	MiscField13= t3.DepName,			--Award Contingent Ben 3
	MiscField14= t4.DepName,			--Award Contingent Ben 4
	MiscField15= t5.DepName,			--Award Contingent Ben 5
	MiscField16= t6.DepName,			--Award Contingent Ben 6
	MiscField17= t7.DepName,			--Award Contingent Ben 7
	MiscField18= t8.DepName,			--Award Contingent Ben 8
	MiscField19= t9.DepName,			--Award Contingent Ben 9
	MiscField20= t10.DepName,			--Award Contingent Ben 10
	MiscField51= t1.DepRelation,			--Award Contingent Rel to ISD1
	MiscField52= t2.DepRelation,			--Award Contingent Rel to ISD2
	MiscField53= t3.DepRelation,			--Award Contingent Rel to ISD3
	MiscField54= t4.DepRelation,			--Award Contingent Rel to ISD4
	MiscField55= t5.DepRelation,			--Award Contingent Rel to ISD5
	MiscField56= t6.DepRelation,			--Award Contingent Rel to ISD6
	MiscField57= t7.DepRelation,			--Award Contingent Rel to ISD7
	MiscField58= t8.DepRelation,			--Award Contingent Rel to ISD8
	MiscField59= t9.DepRelation,			--Award Contingent Rel to ISD9
	MiscField60= t10.DepRelation,			--Award Contingent Rel to ISD10
	MiscField91= t1.Percentage,			--Award Contingent %1
	MiscField92= t2.Percentage,			--Award Contingent %2
	MiscField93= t3.Percentage,			--Award Contingent %3
	MiscField94= t4.Percentage,			--Award Contingent %4
	MiscField95= t5.Percentage,			--Award Contingent %5
	MiscField96= t6.Percentage,			--Award Contingent %6
	MiscField97= t7.Percentage,			--Award Contingent %7
	MiscField98= t8.Percentage,			--Award Contingent %8
	MiscField99= t9.Percentage,			--Award Contingent %9
	MiscField100= t10.Percentage,			--Award Contingent %10
	MiscField131= t1.DepSSN,			--Award Contingent SSN1
	MiscField132= t2.DepSSN,			--Award Contingent SSN2
	MiscField133= t3.DepSSN,			--Award Contingent SSN3
	MiscField134= t4.DepSSN,			--Award Contingent SSN4
	MiscField135= t5.DepSSN,			--Award Contingent SSN5
	MiscField136= t6.DepSSN,			--Award Contingent SSN6
	MiscField137= t7.DepSSN,			--Award Contingent SSN7
	MiscField138= t8.DepSSN,			--Award Contingent SSN8
	MiscField139= t9.DepSSN,			--Award Contingent SSN9
	MiscField140= t10.DepSSN			--Award Contingent SSN10
from 	DataOutMaryKayC03UnumESO DO
left outer join #Beneficiaries t1
			on DO.PersonsID = t1.PersonsID
			and t1.ProductCode = @vAwardProductID
			and t1.IsPrimary = 1
			and t1.SortOrder = 1
left outer join #Beneficiaries t2
			on DO.PersonsID = t2.PersonsID
			and t2.ProductCode = @vAwardProductID
			and t2.IsPrimary = 1
			and t2.SortOrder = 2
left outer join #Beneficiaries t3
			on DO.PersonsID = t3.PersonsID
			and t3.ProductCode = @vAwardProductID
			and t3.IsPrimary = 1
			and t3.SortOrder = 3
left outer join #Beneficiaries t4
			on DO.PersonsID = t4.PersonsID
			and t4.ProductCode = @vAwardProductID
			and t4.IsPrimary = 1
			and t4.SortOrder = 4
left outer join #Beneficiaries t5
			on DO.PersonsID = t5.PersonsID
			and t5.ProductCode = @vAwardProductID
			and t5.IsPrimary = 1
			and t5.SortOrder = 5
left outer join #Beneficiaries t6
			on DO.PersonsID = t6.PersonsID
			and t6.ProductCode = @vAwardProductID
			and t6.IsPrimary = 1
			and t6.SortOrder = 6
left outer join #Beneficiaries t7
			on DO.PersonsID = t7.PersonsID
			and t7.ProductCode = @vAwardProductID
			and t7.IsPrimary = 1
			and t7.SortOrder = 7
left outer join #Beneficiaries t8
			on DO.PersonsID = t8.PersonsID
			and t8.ProductCode = @vAwardProductID
			and t8.IsPrimary = 1
			and t8.SortOrder = 8
left outer join #Beneficiaries t9
			on DO.PersonsID = t9.PersonsID
			and t9.ProductCode = @vAwardProductID
			and t9.IsPrimary = 1
			and t9.SortOrder = 9
left outer join #Beneficiaries t10
			on DO.PersonsID = t10.PersonsID
			and t10.ProductCode = @vAwardProductID
			and t10.IsPrimary = 1
			and t10.SortOrder = 10
--where 	DO.ProductBAFFCode = @vAwardProductID

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 6
		GOTO 	ERRORHANDLER
	END


-- Stamp Beneficiary Info for Optional Product ('14'), Primary Beneficiaries (IsPrimary=0)
update	DO
set	
	MiscField21= t1.DepName,			--Optional Primary Ben 1
	MiscField22= t2.DepName,			--Optional Primary Ben 2
	MiscField23= t3.DepName,			--Optional Primary Ben 3
	MiscField24= t4.DepName,			--Optional Primary Ben 4
	MiscField25= t5.DepName,			--Optional Primary Ben 5
	MiscField26= t6.DepName,			--Optional Primary Ben 6
	MiscField27= t7.DepName,			--Optional Primary Ben 7
	MiscField28= t8.DepName,			--Optional Primary Ben 8
	MiscField29= t9.DepName,			--Optional Primary Ben 9
	MiscField30= t10.DepName,			--Optional Primary Ben 10
	MiscField61= t1.DepRelation,			--Optional Primary Rel to ISD1
	MiscField62= t2.DepRelation,			--Optional Primary Rel to ISD2
	MiscField63= t3.DepRelation,			--Optional Primary Rel to ISD3
	MiscField64= t4.DepRelation,			--Optional Primary Rel to ISD4
	MiscField65= t5.DepRelation,			--Optional Primary Rel to ISD5
	MiscField66= t6.DepRelation,			--Optional Primary Rel to ISD6
	MiscField67= t7.DepRelation,			--Optional Primary Rel to ISD7
	MiscField68= t8.DepRelation,			--Optional Primary Rel to ISD8
	MiscField69= t9.DepRelation,			--Optional Primary Rel to ISD9
	MiscField70= t10.DepRelation,			--Optional Primary Rel to ISD10
	MiscField101= t1.Percentage,			--Optional Primary %1
	MiscField102= t2.Percentage,			--Optional Primary %2
	MiscField103= t3.Percentage,			--Optional Primary %3
	MiscField104= t4.Percentage,			--Optional Primary %4
	MiscField105= t5.Percentage,			--Optional Primary %5
	MiscField106= t6.Percentage,			--Optional Primary %6
	MiscField107= t7.Percentage,			--Optional Primary %7
	MiscField108= t8.Percentage,			--Optional Primary %8
	MiscField109= t9.Percentage,			--Optional Primary %9
	MiscField110= t10.Percentage,			--Optional Primary %10
	MiscField141= t1.DepSSN,			--Optional Primary Ben SSN1
	MiscField142= t2.DepSSN,			--Optional Primary Ben SSN2
	MiscField143= t3.DepSSN,			--Optional Primary Ben SSN3
	MiscField144= t4.DepSSN,			--Optional Primary Ben SSN4
	MiscField145= t5.DepSSN,			--Optional Primary Ben SSN5
	MiscField146= t6.DepSSN,			--Optional Primary Ben SSN6
	MiscField147= t7.DepSSN,			--Optional Primary Ben SSN7
	MiscField148= t8.DepSSN,			--Optional Primary Ben SSN8
	MiscField149= t9.DepSSN,			--Optional Primary Ben SSN9
	MiscField150= t10.DepSSN			--Optional Primary Ben SSN10
from 	DataOutMaryKayC03UnumESO DO
left outer join #Beneficiaries t1
			on DO.PersonsID = t1.PersonsID
			and t1.ProductCode = @vOptionalProductID
			and t1.IsPrimary = 0
			and t1.SortOrder = 1
left outer join #Beneficiaries t2
			on DO.PersonsID = t2.PersonsID
			and t2.ProductCode = @vOptionalProductID
			and t2.IsPrimary = 0
			and t2.SortOrder = 2
left outer join #Beneficiaries t3
			on DO.PersonsID = t3.PersonsID
			and t3.ProductCode = @vOptionalProductID
			and t3.IsPrimary = 0
			and t3.SortOrder = 3
left outer join #Beneficiaries t4
			on DO.PersonsID = t4.PersonsID
			and t4.ProductCode = @vOptionalProductID
			and t4.IsPrimary = 0
			and t4.SortOrder = 4
left outer join #Beneficiaries t5
			on DO.PersonsID = t5.PersonsID
			and t5.ProductCode = @vOptionalProductID
			and t5.IsPrimary = 0
			and t5.SortOrder = 5
left outer join #Beneficiaries t6
			on DO.PersonsID = t6.PersonsID
			and t6.ProductCode = @vOptionalProductID
			and t6.IsPrimary = 0
			and t6.SortOrder = 6
left outer join #Beneficiaries t7
			on DO.PersonsID = t7.PersonsID
			and t7.ProductCode = @vOptionalProductID
			and t7.IsPrimary = 0
			and t7.SortOrder = 7
left outer join #Beneficiaries t8
			on DO.PersonsID = t8.PersonsID
			and t8.ProductCode = @vOptionalProductID
			and t8.IsPrimary = 0
			and t8.SortOrder = 8
left outer join #Beneficiaries t9
			on DO.PersonsID = t9.PersonsID
			and t9.ProductCode = @vOptionalProductID
			and t9.IsPrimary = 0
			and t9.SortOrder = 9
left outer join #Beneficiaries t10
			on DO.PersonsID = t10.PersonsID
			and t10.ProductCode = @vOptionalProductID
			and t10.IsPrimary = 0
			and t10.SortOrder = 10
--where 	DO.ProductBAFFCode = @vOptionalProductID

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 7
		GOTO 	ERRORHANDLER
	END

-- Stamp Beneficiary Info for Optional Product ('14'), Contingent Beneficiaries (IsPrimary=1)
update	DO
set	
	MiscField31= t1.DepName,			--Optional Contingent Ben 1
	MiscField32= t2.DepName,			--Optional Contingent Ben 2
	MiscField33= t3.DepName,			--Optional Contingent Ben 3
	MiscField34= t4.DepName,			--Optional Contingent Ben 4
	MiscField35= t5.DepName,			--Optional Contingent Ben 5
	MiscField36= t6.DepName,			--Optional Contingent Ben 6
	MiscField37= t7.DepName,			--Optional Contingent Ben 7
	MiscField38= t8.DepName,			--Optional Contingent Ben 8
	MiscField39= t9.DepName,			--Optional Contingent Ben 9
	MiscField40= t10.DepName,			--Optional Contingent Ben 10
	MiscField71= t1.DepRelation,			--Optional Contingent Rel to ISD1
	MiscField72= t2.DepRelation,			--Optional Contingent Rel to ISD2
	MiscField73= t3.DepRelation,			--Optional Contingent Rel to ISD3
	MiscField74= t4.DepRelation,			--Optional Contingent Rel to ISD4
	MiscField75= t5.DepRelation,			--Optional Contingent Rel to ISD5
	MiscField76= t6.DepRelation,			--Optional Contingent Rel to ISD6
	MiscField77= t7.DepRelation,			--Optional Contingent Rel to ISD7
	MiscField78= t8.DepRelation,			--Optional Contingent Rel to ISD8
	MiscField79= t9.DepRelation,			--Optional Contingent Rel to ISD9
	MiscField80= t10.DepRelation,			--Optional Contingent Rel to ISD10
	MiscField111= t1.Percentage,			--Optional Contingent %1
	MiscField112= t2.Percentage,			--Optional Contingent %2
	MiscField113= t3.Percentage,			--Optional Contingent %3
	MiscField114= t4.Percentage,			--Optional Contingent %4
	MiscField115= t5.Percentage,			--Optional Contingent %5
	MiscField116= t6.Percentage,			--Optional Contingent %6
	MiscField117= t7.Percentage,			--Optional Contingent %7
	MiscField118= t8.Percentage,			--Optional Contingent %8
	MiscField119= t9.Percentage,			--Optional Contingent %9
	MiscField120= t10.Percentage,			--Optional Contingent %10
	MiscField151= t1.DepSSN,			--Optional Contingent SSN1
	MiscField152= t2.DepSSN,			--Optional Contingent SSN2
	MiscField153= t3.DepSSN,			--Optional Contingent SSN3
	MiscField154= t4.DepSSN,			--Optional Contingent SSN4
	MiscField155= t5.DepSSN,			--Optional Contingent SSN5
	MiscField156= t6.DepSSN,			--Optional Contingent SSN6
	MiscField157= t7.DepSSN,			--Optional Contingent SSN7
	MiscField158= t8.DepSSN,			--Optional Contingent SSN8
	MiscField159= t9.DepSSN,			--Optional Contingent SSN9
	MiscField160= t10.DepSSN			--Optional Contingent SSN10
from 	DataOutMaryKayC03UnumESO DO
left outer join #Beneficiaries t1
			on DO.PersonsID = t1.PersonsID
			and t1.ProductCode = @vOptionalProductID
			and t1.IsPrimary = 1
			and t1.SortOrder = 1
left outer join #Beneficiaries t2
			on DO.PersonsID = t2.PersonsID
			and t2.ProductCode = @vOptionalProductID
			and t2.IsPrimary = 1
			and t2.SortOrder = 2
left outer join #Beneficiaries t3
			on DO.PersonsID = t3.PersonsID
			and t3.ProductCode = @vOptionalProductID
			and t3.IsPrimary = 1
			and t3.SortOrder = 3
left outer join #Beneficiaries t4
			on DO.PersonsID = t4.PersonsID
			and t4.ProductCode = @vOptionalProductID
			and t4.IsPrimary = 1
			and t4.SortOrder = 4
left outer join #Beneficiaries t5
			on DO.PersonsID = t5.PersonsID
			and t5.ProductCode = @vOptionalProductID
			and t5.IsPrimary = 1
			and t5.SortOrder = 5
left outer join #Beneficiaries t6
			on DO.PersonsID = t6.PersonsID
			and t6.ProductCode = @vOptionalProductID
			and t6.IsPrimary = 1
			and t6.SortOrder = 6
left outer join #Beneficiaries t7
			on DO.PersonsID = t7.PersonsID
			and t7.ProductCode = @vOptionalProductID
			and t7.IsPrimary = 1
			and t7.SortOrder = 7
left outer join #Beneficiaries t8
			on DO.PersonsID = t8.PersonsID
			and t8.ProductCode = @vOptionalProductID
			and t8.IsPrimary = 1
			and t8.SortOrder = 8
left outer join #Beneficiaries t9
			on DO.PersonsID = t9.PersonsID
			and t9.ProductCode = @vOptionalProductID
			and t9.IsPrimary = 1
			and t9.SortOrder = 9
left outer join #Beneficiaries t10
			on DO.PersonsID = t10.PersonsID
			and t10.ProductCode = @vOptionalProductID
			and t10.IsPrimary = 1
			and t10.SortOrder = 10
--where 	DO.ProductBAFFCode = @vOptionalProductID

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 8
		GOTO 	ERRORHANDLER
	END



-- Drop the temp table.
drop table #Beneficiaries




RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error - there was a problem inserting into DataOutMaryKayC03UnumESO'
			WHEN 2 THEN 'Error - there was a problem updating volume amounts'
			WHEN 3 THEN 'Error - there was a problem creating/inserting into #Beneficiaries'
			WHEN 4 THEN 'Error - there was a problem updating #Beneficiaries'
			WHEN 5 THEN 'Error - there was a problem updating records for Award/Primary'
			WHEN 6 THEN 'Error - there was a problem updating records for Award/Secondary'
			WHEN 7 THEN 'Error - there was a problem updating records for Optional/Primary'
			WHEN 8 THEN 'Error - there was a problem updating records for Optional/Secondary'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
