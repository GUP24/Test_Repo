create procedure stage.sp_DATAOUT_Mary_Kay_C01_EOI 
							(	
							@intEmployersID 	as int, 
							@intJobsID 		as int,
							@intFileLoadLogID	as int
							)

AS

/******************************************************************
History:	Nathan Johnson		10/19/2004	Created

			Nathan Johnson		03/02/2005	Modified
											Added a JOIN to make sure that if there are more than one
											pending records, the latest one gets used to report "requested volumes".
			
			Thuy Bui			04/28/2005	Changed "65" to "@intJobsID"
			
			Thuy Bui			05/04/2005	Changed "@intJobsID" to "@intEmployersID"
											td #3475
											For the event indicator field:
												If event date is between 1/1/200X and 3/1/200X then populate with 'A'.
												If not, then populate with 'O'.
												
			Gopala				01/10/2008	Modified	TD #2794
											Include Product 15.
											
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

/*
	DECLARE @intEmployersID		int
	DECLARE	@intJobsID 			int
	DECLARE	@intFileLoadLogID	int
	
	SET @intEmployersID 		= 65
	SET @intJobsID 				= 556
	SET @intFileLoadLogID		= -1
*/

/*
declare @vAwardProductID varchar(2),
	@vOptionalProductID varchar(2)

select  @vAwardProductID = '13',
	@vOptionalProductID = '14'
*/


DECLARE	@cStartDate		char(10)
DECLARE	@cEndDate		char(10)


SET	@cStartDate = '01/01/' + CAST(YEAR(GETDATE()) AS varchar)
SET	@cEndDate 	= '03/01/' + CAST(YEAR(GETDATE()) AS varchar)


-- Stamp in the Persons's data
Insert 	into DataOutMaryKayC01UnumEOI 
		(
		[mapEmployersID],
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
		[EELocation],
		[EEFirstName],
		[EEMiddleInitial],
		[EELastName],
		[EEHomeNumber],
		[EEWorkNumber],
		[EEStreet1],
		[EEStreet2],
		[EECity],
		[EEState],
		[EEZipCode],
		[EECountry],
		[EEEmail],
		[EEGender],
		[EEBirthDate],
		[EEHireDate],
		[EESalary],
		[EESalaryMode],
		[EEBonus]
		)
select 	distinct
		@intEmployersID,		--[mapEmployersID]
		@intJobsID,				--[mapJobsID]
		@intFileLoadLogID,		--[mapFileLoadLogID]
		P.PersonsID,			--[PersonsID]
		P.MapperID,				--[SubscriberMapperID]
		1,						--[IsSubscriber]
		P.MapperID,				--[PersonsMapperID]
		P.MapperID,				--[MapperID]
		'00596321',				--[PolicyNumber]
		'0001', 				--[Division]
		'EOI',					--[ServiceIndicator]
		CASE
			WHEN PPC.[EventDate] BETWEEN @cStartDate AND @cEndDate THEN 'A'
			ELSE 'O'
		END, 					--[EventIndicator]
		replace(P.SSN, '-', ''),--[EESSN]
		'SSN',					--[EESSNType]
		P.EmployerKey,			--[EEID]
		null,					--[EELocation]
		upper(P.FirstName),		--[EEFirstName]
		LEFT(P.MiddleName, 1),	--[EEMiddleInitial]
		upper(P.LastName),		--[EELastName]
		P.HomePhone,			--[EEHomeNumber]
		P.WorkPhone,			--[EEWorkNumber]
		upper(P.Address),		--[EEStreet1]
		upper(P.Address2),		--[EEStreet2]
		upper(P.City),			--[EECity]
		upper(P.State),			--[EEState]
		P.Zip,					--[EEZip]
		case 	
			when P.State = 'FC'	then P.Country
			when P.State in ('AB', 'BC', 'MB', 'NB', 'NL', 'NT', 'NS', 
					'NU', 'ON', 'PE', 'QC', 'SK', 'YT')		
								then 'CANADA' 
			else 'USA' 
		end,		--[EECountry]
		upper(P.Email),			--[EEEmail]
		case P.eeGenderID 
			when 1 then 'M' 
			when 2 then 'F' 	--[EEGender]
			else null 
		end,
		convert(varchar, P.DateOfBirth, 101),		--[EEBirthDate]
		convert(varchar, P.HireDate, 101),		--[EEHireDate]
		floor(SAL.Salary1Value),			--[EESalary]
		'1',					--[EESalaryMode]
		null					--[EEBonus]
from	Persons50 P
		join 	PendingPersCoverage50 PPC	on	P.mapJobsID = PPC.mapJobsID
											and	P.PersonsID = PPC.PersonsID
		join 	camProducts PROD			on	P.EmployersID = PROD.EmployersID
											and	PPC.ProductsID = PROD.ProductsID
		join 	PersonSalaryValue50 SAL		on 	P.PersonsID = SAL.PersonsID
		--	join 	camClasses CLASS
		--		on	CLASS.EmployersID = P.EmployersID
		--		and	CLASS.eeClassID	= P.eeClassID
where 	P.mapJobsID = @intJobsID
-- TD #2794
and		PROD.EmployerKey in ('13', '14', '15', '16', '18')
and		PPC.CoverageEndDate is Null
--	and	CLASS.[EmployerKey] != '6'	
--	order by P.SSN
	

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 1
		GOTO 	ERRORHANDLER
	END


/*** Update the table with Person's Volume amounts ***/
-- Update the Person's Volumes for EE Voluntary Life (Product '14', '15')
update 	DO
set		EEVolLifeCurrentVolume	= 	floor(PC.Volume),
		EEVolLifeReqVolume		= 	floor(PPC.Volume),
		EEVolLifeAmtUnderwrite	= 	floor(PPC.Volume - PC.Volume)
from 	DataOutMaryKayC01UnumEOI DO
		join 	PendingPersCoverage50 PPC	on	DO.mapJobsID = PPC.mapJobsID
											and	DO.PersonsID = PPC.PersonsID
		inner join
		(	select PersonsCoverageID, 'DataChangeDate' = max(DataChangeDate) 
			from PendingPersCoverage50
			where EmployersID = @intEmployersID
			group by PersonsCoverageID
		) MaxPPC							on 	PPC.PersonsCoverageID = MaxPPC.PersonsCoverageID
											and PPC.DataChangeDate = MaxPPC.DataChangeDate
		join	PersonCoverage50 PC			on 	PPC.mapJobsID = PC.mapJobsID
											and PPC.PersonsCoverageID = PC.PersonsCoverageID 
		join 	camProducts PROD			on	PPC.EmployersID = PROD.EmployersID
											and	PPC.ProductsID = PROD.ProductsID
-- TD #2794
where 	PROD.EmployerKey IN ('14', '15')

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 2
		GOTO 	ERRORHANDLER
	END


-- Update the Person's Volumes for Spouse Life (Product '16')
update 	DO
set		SPLifeCurrentVolume	= floor(PC.Volume),
		SPLifeReqVolume		= floor(PPC.Volume),
		SPLifeAmtUnderwrite	= floor(PPC.Volume - PC.Volume)
from 	DataOutMaryKayC01UnumEOI DO
		join 	PendingPersCoverage50 PPC	on	DO.mapJobsID = PPC.mapJobsID
											and	DO.PersonsID = PPC.PersonsID
		inner join
		(	select PersonsCoverageID, 'DataChangeDate' = max(DataChangeDate) 
			from PendingPersCoverage50
			where EmployersID = @intEmployersID
			group by PersonsCoverageID
		) MaxPPC							on 	PPC.PersonsCoverageID = MaxPPC.PersonsCoverageID
											and PPC.DataChangeDate = MaxPPC.DataChangeDate
		join	PersonCoverage50 PC			on 	PPC.mapJobsID = PC.mapJobsID
											and PPC.PersonsCoverageID = PC.PersonsCoverageID 
		join 	camProducts PROD			on	PPC.EmployersID = PROD.EmployersID
											and	PPC.ProductsID = PROD.ProductsID
where 	PROD.EmployerKey = '16'

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 2
		GOTO 	ERRORHANDLER
	END


-- Update the Person's Volumes for Child Life (Product '18')
update 	DO
set		CHLifeCurrentVolume	= floor(PC.Volume),
		CHLifeReqVolume		= floor(PPC.Volume),
		CHLifeAmtUnderwrite	= floor(PPC.Volume - PC.Volume)
from 	DataOutMaryKayC01UnumEOI DO
		join 	PendingPersCoverage50 PPC	on	DO.mapJobsID = PPC.mapJobsID
											and	DO.PersonsID = PPC.PersonsID
		inner join
		(	select PersonsCoverageID, 'DataChangeDate' = max(DataChangeDate) 
			from PendingPersCoverage50
			where EmployersID = @intEmployersID
			group by PersonsCoverageID
		) MaxPPC							on 	PPC.PersonsCoverageID = MaxPPC.PersonsCoverageID
											and PPC.DataChangeDate = MaxPPC.DataChangeDate
		join	PersonCoverage50 PC			on 	PPC.mapJobsID = PC.mapJobsID
											and PPC.PersonsCoverageID = PC.PersonsCoverageID 
		join 	camProducts PROD			on	PPC.EmployersID = PROD.EmployersID
											and	PPC.ProductsID = PROD.ProductsID
where 	PROD.EmployerKey = '18' 

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 2
		GOTO 	ERRORHANDLER
	END


RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage = 
		CASE @intError
			WHEN 1 THEN 'Error - there was a problem inserting into DataOutMaryKayC01UnumEOI'
			WHEN 2 THEN 'Error - there was a problem updating volume amounts'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
