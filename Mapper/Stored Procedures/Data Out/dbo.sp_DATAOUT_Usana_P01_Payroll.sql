create procedure stage.sp_DATAOUT_Usana_P01_Payroll
							(	
							@intEmployersID 	as int, 
							@intJobsID 		as int,
							@intFileLoadLogID	as int
							)

AS

/******************************************************************
Purpose :  

Inputs  :   
		
Returns :   	None

History:	Nathan Johnson		10/18/2004	Created

*******************************************************************/

DECLARE	@intError		int
DECLARE	@varMessage		varchar(255)
DECLARE	@varSPName		varchar(50)


/*
	DECLARE @intEmployersID 	int
	DECLARE @intJobsID		int
	DECLARE	@intFileLoadLogID	int
	SET 	@intEmployersID 	= 25
	SET 	@intJobsID 		= 333
	SET	@intFileLoadLogID	= -1
*/


SET NOCOUNT ON

-- Delete the DataOutUsanaP01Payroll Table
DELETE	
FROM	DataOutUsanaP01Payroll
WHERE	mapJobsID = @intJobsID


-- Insert Records for all Active Employees
Insert into DataOutUsanaP01Payroll (
	mapEmployersID,
	mapJobsID,
	mapFileLoadLogID,
	PersonsID,
	SubscriberMapperID,
	IsSubscriber,
	PersonsMapperID,
	MapperID,
	LastName,
	FirstName,
	SSN
	)
	select distinct
		@intEmployersID,
		@intJobsID,
		@intFileLoadLogID,
		P.PersonsID,
		P.MapperID,
		1,
		P.MapperID,
		P.MapperID,
		P.LastName,
		P.FirstName,
		P.SSN
	from 	Persons50 P
		INNER JOIN PersonCoverage50 AS PC
			ON PC.[PersonsID] = P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON PROD.[ProductsID] = PC.[ProductsID]
	where 	P.mapJobsID = @intJobsID
	and	PROD.EmployerKey IN ('1', '2', '19', '20')
	and 	eePersonStatusID != 1

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 1
		GOTO 	ERRORHANDLER
	END


-- Update the PayPeriodCost for Medical + Dental
update 	DO
set 	Med_Den_PPP = a.Med_Dent_Cost
FROM	DataOutUsanaP01Payroll DO
inner JOIN (
	select MapperID, 'Med_Dent_Cost' = sum(PC.PayPeriodCostPre) +  sum(PC.PayPeriodCostPost)
	FROM 	Persons50 AS P
		INNER JOIN PersonCoverage50 AS PC
			ON PC.[PersonsID] = P.[PersonsID]
		INNER JOIN camProducts AS PROD
			ON PROD.[ProductsID] = PC.[ProductsID]
	WHERE 	P.mapJobsID = @intJobsID
	AND	PROD.EmployerKey in ('1', '2')
	group by MapperID
) a
	on DO.MapperID = a.MapperID
WHERE 	DO.mapJobsID = @intJobsID

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 2
		GOTO 	ERRORHANDLER
	END


-- Update the PayPeriodCost and Goal Amount for HC FSA
update 	DO
SET	HCA_PPP = PC.PayPeriodCostPre + PC.PayPeriodCostPost,
	HCA_Annual = PC.GoalAmount
FROM	DataOutUsanaP01Payroll DO
JOIN 	Persons50 AS P
		ON DO.MapperID = P.MapperID
	INNER JOIN PersonCoverage50 AS PC
		ON PC.[PersonsID] = P.[PersonsID]
	INNER JOIN camProducts AS PROD
		ON PROD.[ProductsID] = PC.[ProductsID]
WHERE 	DO.mapJobsID = @intJobsID 
AND 	PROD.EmployerKey = '19'

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 2
		GOTO 	ERRORHANDLER
	END


-- Update the PayPeriodCost for and Goal Amount DC FSA
update 	DO
SET	DCA_PPP = PC.PayPeriodCostPre + PC.PayPeriodCostPost,
	DCA_Annual = PC.GoalAmount
FROM	DataOutUsanaP01Payroll DO
JOIN 	Persons50 AS P
		ON DO.MapperID = P.MapperID
	INNER JOIN PersonCoverage50 AS PC
		ON PC.[PersonsID] = P.[PersonsID]
	INNER JOIN camProducts AS PROD
		ON PROD.[ProductsID] = PC.[ProductsID]
WHERE 	DO.mapJobsID = @intJobsID 
AND 	PROD.EmployerKey = '20'

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 2
		GOTO 	ERRORHANDLER
	END


-- Update the Total PayPeriodCost for all Products
update  DO
SET	Total_PPP_Amount = convert(numeric(8,2), Med_Den_PPP) + convert(numeric(8,2), HCA_PPP) + convert(numeric(8,2), DCA_PPP) 
FROM	DataOutUsanaP01Payroll DO
WHERE 	DO.mapJobsID = @intJobsID 

IF @@ERROR != 0 
	BEGIN
		SET 	@intError = 2
		GOTO 	ERRORHANDLER
	END


-- Update the EffectiveDate with the PayrollSnapDate
-- Find the PayrollSnapDate.
declare @varPayCycleID varchar(4),
	@PayrollSnapDate datetime

EXEC sp_mapGetDBRegValue	@intEmployersID,   
				@intJobsID,   
				'ConsolidatePayroll',
				@varPayCycleID OUTPUT  

set @varPayCycleID = isnull(@varPayCycleID, '60')
  
SELECT  TOP 1 @PayrollSnapDate = PayrollSnapDate   
FROM  	camPayCalendar CAL  
INNER 	JOIN camPayCycle CYC ON CAL.PayCycleID = CYC.PayCycleID  
WHERE  	CYC.EmployerKey = @varPayCycleID 
AND  	CAL.PayrollFeedDate <= GetDate()  
ORDER BY  PayrollFeedDate DESC  
    
-- Update the table.
update 	DO
SET	Effective_Date = convert(varchar, @PayrollSnapDate, 101)
FROM	DataOutUsanaP01Payroll DO
WHERE 	DO.mapJobsID = @intJobsID 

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
			WHEN 1 THEN 'There was a problem inserting records into DataOutUsanaP01Payroll'
			WHEN 2 THEN 'There was a problem updating records in DataOutUsanaP01Payroll'
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)
	
	RETURN

go
dba.stagetodbo
go
