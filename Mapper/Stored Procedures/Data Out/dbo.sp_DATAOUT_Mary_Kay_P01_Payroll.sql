create procedure stage.sp_DATAOUT_Mary_Kay_P01_Payroll 
							(	
							@intEmployersID 	as int, 
							@intJobsID 		as int,
							@intFileLoadLogID	as int
							)

AS

/******************************************************************
History:	Nathan Johnson		10/20/2004	Created

			Thuy Bui			12/23/2004	We should report BAFF code for Class ID not system id
			
			Richard W Collins	10/27/2005	TD#346 	- Added CoverageIndicator field
													- Modified data pull to only get active MKI Employees
													- Adding AD&D records to DataOut table for those employees without a 
													  coverage record in Campus.
													  
			Gopala				01/28/2008	TD#2838 - Added new mapping for ProductID and CoverageIndicator.
*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)

/*
	DECLARE @intEmployersID		int
	DECLARE	@intJobsID 		int
	DECLARE	@intFileLoadLogID	int
	SET @intEmployersID 		= 65
	SET @intJobsID 			= 545
	SET @intFileLoadLogID		= -1
*/



insert 	into DataOutMaryKayP01Payroll 
		(
		mapEmployersID,
		mapJobsID,
		mapFileLoadLogID,
		PersonsID,
		SubscriberMapperID,
		IsSubscriber,
		PersonsMapperID,
		DependentsMapperID,
		MapperID,
		EmployerKey,
		FirstName,
		LastName,
		SSN,
		MonthlyPremium,
		StatusIndicator,
		DebutDate,
		CoverageBeginDate,
		CoverageEndDate,
		ProductID,
		ProductName,
		ClassID,
		CoverageIndicator,
		ProductBAFFCode,
		OptionBAFFCode,
		ProcessOrder
		)
select 	
		@intEmployersID,					--mapEmployersID
		@intJobsID,						--mapJobsID
		@intFileLoadLogID,					--mapFileLoadLogID
		P.PersonsID,						--PersonsID
		P.MapperID,						--SubscriberMapperID
		1,							--IsSubscriber
		P.MapperID,						--PersonsMapperID
		null,							--DependentsMapperID
		P.MapperID,						--MapperID
		P.EmployerKey,						--EmployerKey
		P.FirstName,						--FirstName
		P.LastName,						--LastName
		P.SSN, 							--SSN	
		PC.MonthlyCostPre + PC.MonthlyCostPost,			--MonthlyPremium
		'1',	--StatusIndicator - Active
		convert(varchar, P.HireDate, 101),			--DebutDate
		convert(varchar, PC.CoverageBeginDate, 101),		--CoverageBeginDate
		convert(varchar, PC.CoverageEndDate, 101),		--CoverageEndDate
		case PROD.EmployerKey 					--ProductID				
			when '13' then '1'  -- Award Life 
			when '7'  then '2'  -- Award AD&D 
			when '14' then '3'  -- Optional Life 
			when '8'  then '4'  -- Optional AD&D 
			when '16' then '5'  -- Spouse Life 
			when '10' then '6'  -- Spouse AD&D 
			when '18' then '7'  -- Child Life 
			when '12' then '8'  -- Child AD&D 
			--TD #2838
			when '9'  then '9'  -- Optional NSD AD&D
			when '15' then '10' -- Optional NSD Life
			else null 
		end,
		PROD.ProductName,					--ProductName
		C.EmployerKey,						--ClassID
		--TD #2838
		Case when O.OptionsID In (4918,4919,4920,4921,4922,4923,4924,4926,4929,4937,4939,4943,4941,7882,7886,7884,7887,7888,7889) and PC.[CoverageEndDate] IS NULL  then '1'
				else '0'
		end,						--CoverageIndicator
		PROD.EmployerKey,					--ProductBAFFCode
		O.EmployerKey,						--OptionBAFFCode
		1									--ProcessOrder
from	Persons50 P
		join 	PersonCoverage50 PC		on	P.mapJobsID 	= 	PC.mapJobsID
										and	P.EmployersID 	= 	PC.EmployersID
										and	P.PersonsID 	= 	PC.PersonsID
		join 	camProducts PROD		on	P.EmployersID 	= 	PROD.EmployersID
										and	PC.ProductsID 	= 	PROD.ProductsID
		join 	camOptions O			on	P.EmployersID 	= 	O.EmployersID
										and	PC.OptionsID 	= 	O.OptionsID
		join	camClasses C			on	C.EmployersID 	= 	P.EmployersID
										and	C.eeClassID 	= 	P.eeClassID
where 	P.mapJobsID = @intJobsID
-- send only active MKI employees
and 	P.[eePersonStatusID] = 14
order by 
		P.SSN, 
		PROD.EmployerKey



-- Insert AD&D on file if the employee does not have a coverage record on Campus
-- This is to inform MKI they are not covered without listing the PC record in Campus to 
-- keep in a secret from the Employee .... (boggle)

insert 	into DataOutMaryKayP01Payroll 
		(
		mapEmployersID,
		mapJobsID,
		mapFileLoadLogID,
		PersonsID,
		SubscriberMapperID,
		IsSubscriber,
		PersonsMapperID,
		DependentsMapperID,
		MapperID,
		EmployerKey,
		FirstName,
		LastName,
		SSN,
		MonthlyPremium,
		StatusIndicator,
		DebutDate,
		CoverageBeginDate,
		CoverageEndDate,
		ProductID,
		ProductName,
		ClassID,
		CoverageIndicator,
		ProductBAFFCode,
		OptionBAFFCode,
		ProcessOrder
		)
select 	Distinct
		@intEmployersID,					--mapEmployersID
		@intJobsID,						--mapJobsID
		@intFileLoadLogID,					--mapFileLoadLogID
		P.PersonsID,						--PersonsID
		P.MapperID,						--SubscriberMapperID
		1,							--IsSubscriber
		P.MapperID,						--PersonsMapperID
		null,							--DependentsMapperID
		P.MapperID,						--MapperID
		P.EmployerKey,						--EmployerKey
		P.FirstName,						--FirstName
		P.LastName,						--LastName
		P.SSN, 							--SSN	
		'0',			--MonthlyPremium
		'1',	--StatusIndicator - Active
		convert(varchar, P.HireDate, 101),					--DebutDate
		convert(varchar, P.ClassDate, 101),					--CoverageBeginDate
		NULL,												--CoverageEndDate
		'2',  -- ProductID - Award AD&D 
		'Award AD&D - Policy No. 596250',  -- ProductName - Campus
		C.EmployerKey,						--ClassID
		'0', --CoverageIndicator
		'7',					--ProductBAFFCode
		'',						--OptionBAFFCode
		2						-- ProcessOrder
from	Persons50 P
		left join 	PersonCoverage50 PC		on	P.mapJobsID 	= 	PC.mapJobsID
											and	P.EmployersID 	= 	PC.EmployersID
											and	P.PersonsID 	= 	PC.PersonsID
		join 	camProducts PROD			on	P.EmployersID 	= 	PROD.EmployersID
											and	PC.ProductsID 	= 	PROD.ProductsID
		join 	camOptions O				on	P.EmployersID 	= 	O.EmployersID
											and	PC.OptionsID 	= 	O.OptionsID
		join	camClasses C				on	C.EmployersID 	= 	P.EmployersID
											and	C.eeClassID 	= 	P.eeClassID
where 	P.mapJobsID = @intJobsID
-- send only active MKI employees
and 	P.[eePersonStatusID] = 14
-- without an AD&D coverage record 
and		ISNULL(PC.[EmployerKey],'') != '2'


/* 

	Error Out any duplicate AD&D coverage records 

*/
UPDATE 	DO
SET		DO.[ErrorFlag] = '91'
FROM	DataOutMaryKayP01Payroll DO
WHERE	PersonsID In
(
	SELECT	PersonsID
	FROM	DataOutMaryKayP01Payroll
	WHERE	mapJobsID = @intJobsID
	AND		ProductID = '2'
	Group by PersonsID
	Having  Count(PersonsID) > 1
)
AND		ProcessOrder = 2
AND		mapJobsID = @intJobsID

/* 

	ISD Revision 2005.11
	Set MonthlyPremium to 0.00 when CoverageIndicator = 0

*/

UPDATE 	DO
SET 	DO.[MonthlyPremium] = '0.00'
FROM	DataOutMaryKayP01Payroll DO
WHERE	DO.[mapJobsID] = @intJobsID
AND		DO.[CoverageIndicator] = 0


		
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
			WHEN 1 THEN 'Error - there was a problem inserting into DataOutMaryKayP01Payroll'
			WHEN 2 THEN 'Error - there was a problem inserting AD&D data into DataOutMaryKayP01Payroll'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
