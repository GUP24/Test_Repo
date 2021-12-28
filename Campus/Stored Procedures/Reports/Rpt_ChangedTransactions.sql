if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Rpt_ChangedTransactions]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_ChangedTransactions]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO


/**************************************************************************************************
FOR:		Changed Transactions
CAMPUS VERSION:	4.0 
DATE CREATED:	[7/24/2002] 
AUTHOR: 	[JChospail]
DESCRIPTION:	Displays changes/transactions in plans made by employees in the entered period
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
8/30/2002			For ttweb #2417 
10/23/2002	Jchospail	Changed for TTWEB #2854 The results were being selected according to change date of the old value. 
				modified the logic so that we select results based on the new value which is the actual change date.
10/28/2002	Jchospail	Added Effective date and Transaction Date for ttweb #2896 and incorporated NULL handling while comparing fields.
11/5/2002	Jchospail	Removed the criteria that checks that whether the coverage is effective within the specified period as per spec version 1.4
12/4/2002	Jchospail	Added logic to check whether Coverage end date has changed as per spec version 1.6
3/21/2003	sdarisipudi	Modified for Ver5.0 and converted to Standard Report.
12/16/2003	pphillips	Modified for TTWEB 4621.  Added Event Name to query result.
01/21/2004	sdarisipudi	Changes done to increase the performance of this report.
02/11/2004	njohnson	Completely re-wrote proc for ttweb 5877, and to address the issue where only the most recent change during the 
				time period is shown.  Now it will show all qualified changes.  Also added the HireDate and Class per the 
				updated spec.
02/19/2004	njohnson	Removed "WITH ENCRYPTION", added "WITH RECOMPILE".  Also added logic to include future-effective coverages 
				(from the AppPersonCoverage table), and also added ProductOrder for sorting.
				See also ttweb #'s 5856, 5877, 5976, 6051, 6052, 6053
02/26/2004	njohnson	Added logic to throw an error (to be evaluated by RPT) if 'All Products' is selected, and the date range is 
				greater than one month (31 days).  Also added logic to correctly evaluate future-effective coverage changes.
04/29/2004	cknight		TestDirector #532.  Records are being selected for employees that terminated more than a 
				year ago because the terminationAssignmentDate was populated.  This was caused by the
				section that selects the old values filtering out records more than a year old.  Thus, 
				when comparing the previous values with the current values, real values were compared to 	
				nulls.  I'm taking out the filter.
***************************************************************************************************/

CREATE PROCEDURE dbo.Rpt_ChangedTransactions 
(@BeginDate DateTime, @EndDate DateTime , @ParamProductsID int, @AdminID int , @EmployersID int, @GroupID int)
WITH RECOMPILE  -- We want this to compile exactly one time each run.
AS

--To test, uncomment the next 2 lines and put in the correct test values.
--Declare @BeginDate DateTime, @EndDate DateTime , @ParamProductsID int, @AdminID int , @EmployersID int, @GroupID int
--select @BeginDate = '1/1/2006', @EndDate = '1/5/2006' , @ParamProductsID = 0, @AdminID = 489 , @EmployersID = 24, @GroupID = 11

SET NOCOUNT ON

declare @EndDatePlusOne datetime,
	@PCID int, 
	@PersonsID int,
	@ProductsID int,
	@eeEventsID int,
	@CoverageChangeDate datetime,
	@New_OptionsID int,
	@New_eeCoverageLevelsID int,
	@New_CoverageEndDate datetime,
	@New_PayPeriodCost decimal(18,2),
	@New_Volume decimal(18,2),
	@New_DataChangeDate datetime, 
	@New_UpNum money,
	@Old_OptionsID int,
	@Old_eeCoverageLevelsID int,
	@Old_CoverageEndDate datetime,
	@Old_PayPeriodCost decimal(18,2),
	@Old_Volume decimal(18,2),
	@Old_DataChangeDate datetime, 
	@Old_UpNum money,
	@RecordPosition int,
	@RecordCount int

-- set @ParamProductsID to 0 if it is null....
if @ParamProductsID is null 
	set @ParamProductsID = 0

-- Error out if user selected 'All Products' for a date range greater than one month...  njohnson 2/26/2004
if @ParamProductsID=0 and datediff(dd,@BeginDate,@EndDate) > 31
begin
select  'PersonsCoverageID'=null, 'PersonsID'=null, 'LastName'=null, 'FirstName'=null, 'SSN'=null, 'Address'=null, 'Address2'=null, 
	'City'=null, 'State'=null, 'Zip'=null, 'Class'=null, 'HireDate'=null, 'Location'=null, 'Gender'=null, 'ProductOrder'=null, 
	'Product'=null, 'OldCoverageName'=null, 'OldTier'=null, 'NewCoverageName'=null, 'NewTier'=null, 'OldVolume'=null, 
	'NewVolume'=null, 'OldDeduction'=null, 'NewDeduction'=null, 'OldCovEndDate'=null, 'NewCovEndDate'=null, 
	'Effective Date'=null, 'TransactionDate'=null, 
	'Event' = 'Rpt Range Too Large', 
	'EmployerName'=(select [name] from Employers where EmployersID = @EmployersID), 
	'Scope' = 'All Products'
return
end

set @BeginDate = ltrim(datepart(mm,@BeginDate)) + '/'+ ltrim(datepart(dd,@BeginDate))+ '/'+ ltrim(datepart(yy,@BeginDate)) 
set @EndDate = ltrim(datepart(mm,@EndDate)) + '/'+ ltrim(datepart(dd,@EndDate))+ '/'+ ltrim(datepart(yy,@EndDate))
set @EndDatePlusOne = DateAdd(dd, 1, @EndDate)

-- Use a table variable so the proc does not recompile every time...
declare @HistoryView table (
	PCID int, 
	PersonsID int,
	EmployersID int,
	ProductsID int,
	eeEventsID int,
	CoverageChangeDate datetime,
	New_OptionsID int,
	New_eeCoverageLevelsID int,
	New_CoverageEndDate datetime,
	New_PayPeriodCost decimal(18,2),
	New_Volume decimal(18,2),
	New_DataChangeDate datetime, 
	New_UpNum money,
	Old_OptionsID int,
	Old_eeCoverageLevelsID int,
	Old_CoverageEndDate datetime,
	Old_PayPeriodCost decimal(18,2),
	Old_Volume decimal(18,2),
	Old_DataChangeDate datetime, 
	Old_UpNum money)

Create Table #PersonsCoverageHistory(
	PersonsCoverageID int, 
	PersonsID int, 
	ProductsID int, 
	eeEventID int,
	CoverageChangeDate smalldatetime, 
	OptionsID int, 
	eeCoverageLevelsID int, 
	CoverageEndDate smalldatetime, 
	PayPeriodCost decimal(18,8),
	Volume decimal(18,8), 
	HistoryDataChangeDate smalldatetime, 
	UpdateNumber money,
	RecordPosition int identity(1,1))

-- Declaring the cursor for PersonCoverageHistory records.
-- Sometimes there are multiple records for the same PCID and HistoryDataChangeDate, and when this
-- is the case, the record with the highest UpdateNumber is considered the "real" record that we
-- want.  The derived table 'a' gets all PCIDs, HistDCDates, and UpdateNumbers during the date 
-- range.  The derived table 'b' returns the PCID, HistDCDate, and only the highest UpdateNumber 
-- for each.  Then we select the corresponding details from the records in PersonCoverageHistory.
-- (We also filter on the Product, if one is specified.)
if @ParamProductsID = 0  
	begin
		insert	into #PersonsCoverageHistory(PersonsCoverageID,PersonsID,ProductsID,eeEventID,CoverageChangeDate, 
							OptionsID,eeCoverageLevelsID,CoverageEndDate,PayPeriodCost,
							Volume,HistoryDataChangeDate,UpdateNumber)
		select  PCH.PersonsCoverageID, PCH.PersonsID, PCH.ProductsID, PCH.eeEventID,
			PCH.CoverageChangeDate, PCH.OptionsID, PCH.eeCoverageLevelsID, PCH.CoverageEndDate, 
			'PayPeriodCost' = CASE WHEN PCH.TaxFlag = '1' THEN PCH.PayPeriodCostPre ELSE  PCH.PayPeriodCostPost END,
			PCH.Volume, PCH.HistoryDataChangeDate, PCH.UpdateNumber
		from 	PersonCoverageHistory PCH
			join 	(
				select a.personscoverageid, a.historydatachangedate, 'updatenumber' = max(a.updatenumber)
				from 	(
					select 	personscoverageid, historydatachangedate, updatenumber
					from 	personcoveragehistory
					where 	historydatachangedate >= @BeginDate
					   	and historydatachangedate <= @EndDatePlusOne
					   	and employersid = @EmployersID
					) a
				group by a.personscoverageid, a.historydatachangedate 
				) b
				on  PCH.PersonsCoverageID = b.PersonsCoverageID
				and PCH.HistoryDataChangeDate = b.HistoryDataChangeDate
				and PCH.UpdateNumber = b.UpdateNumber
		where 	PCH.historydatachangedate >= @BeginDate
		  	and PCH.historydatachangedate <= @EndDatePlusOne
		  	and PCH.employersid = @EmployersID
		order by 1, PCH.historydatachangedate
	end
else
	begin
		insert	into #PersonsCoverageHistory(PersonsCoverageID,PersonsID,ProductsID,eeEventID,CoverageChangeDate, 
							OptionsID,eeCoverageLevelsID,CoverageEndDate,PayPeriodCost,
							Volume,HistoryDataChangeDate,UpdateNumber)
		select  PCH.PersonsCoverageID, PCH.PersonsID, PCH.ProductsID, PCH.eeEventID,
			PCH.CoverageChangeDate, PCH.OptionsID, PCH.eeCoverageLevelsID, PCH.CoverageEndDate, 
			'PayPeriodCost' = CASE WHEN PCH.TaxFlag = '1' THEN PCH.PayPeriodCostPre ELSE  PCH.PayPeriodCostPost END,
			PCH.Volume, PCH.HistoryDataChangeDate, PCH.UpdateNumber
		from 	PersonCoverageHistory PCH
			join 	(
				select a.personscoverageid, a.historydatachangedate, 'updatenumber' = max(a.updatenumber)
				from 	(
					select 	personscoverageid, historydatachangedate, updatenumber
					from 	personcoveragehistory
					where 	historydatachangedate >= @BeginDate
					   	and historydatachangedate <= @EndDatePlusOne
					   	and employersid = @EmployersID
					) a
				group by a.personscoverageid, a.historydatachangedate 
			     	) b
				on  PCH.PersonsCoverageID = b.PersonsCoverageID
				and PCH.HistoryDataChangeDate = b.HistoryDataChangeDate
				and PCH.UpdateNumber = b.UpdateNumber
		where 	PCH.historydatachangedate >= @BeginDate
		  	and PCH.historydatachangedate <= @EndDatePlusOne
		  	and PCH.employersid = @EmployersID
		  	and PCH.ProductsID = @ParamProductsID
		order by 1, PCH.historydatachangedate
	end

SELECT	@RecordCount = count(*), @RecordPosition = 1 FROM #PersonsCoverageHistory

-- This loops through each of the "qualifying" records in the cursor, and finds the 
-- "previous" record in the PersonCoverageHistory table.
while (@RecordPosition <= @RecordCount)
   begin
	SELECT	@PCID = PersonsCoverageID, @PersonsID = PersonsID, @ProductsID = ProductsID, @eeEventsID = eeEventID, 
		@CoverageChangeDate = CoverageChangeDate, @New_OptionsID = OptionsID, 
		@New_eeCoverageLevelsID = eeCoverageLevelsID, @New_CoverageEndDate = CoverageEndDate, 
		@New_PayPeriodCost = PayPeriodCost, @New_Volume = Volume, @New_DataChangeDate = HistoryDataChangeDate, 
		@New_UpNum = UpdateNumber
	FROM	#PersonsCoverageHistory
	WHERE	RecordPosition = @RecordPosition

	-- Get the most recent record from PersonCoverageHistory table that is before
	-- the fetched record... this is the record for the "old" values, i.e., what the 
	-- coverage is changing "from".
	-- To do this, we select the Top 1 record that is sorted by HistoryDataChangeDate DESC, 
	-- and then UpdateNumber DESC.  The UpdateNumber is used as a tie-break when more than
	-- one record has the same PersonsCoverageID and HistoryDataChangeDate.
	select Top 1 
		@Old_OptionsID		= a.OptionsID,
		@Old_eeCoverageLevelsID	= a.eeCoverageLevelsID,
		@Old_CoverageEndDate	= a.CoverageEndDate,
		@Old_PayPeriodCost	= a.PayPeriodCost,
		@Old_Volume		= a.Volume,
		@Old_DataChangeDate	= a.HistoryDataChangeDate,
		@Old_UpNum		= a.UpdateNumber
	from (
		select  OptionsID, eeCoverageLevelsID, CoverageEndDate, 
			'PayPeriodCost' = CASE WHEN TaxFlag = '1' THEN PayPeriodCostPre ELSE  PayPeriodCostPost END,
			Volume, HistoryDataChangeDate, UpdateNumber
		from 	PersonCoverageHistory 
		where --historydatachangedate >= DATEADD(day, -365, @BeginDate) and --Commented out on 4/29/2004 TD #532
		historydatachangedate <= @EndDatePlusOne
		and employersid = @EmployersID
		and PersonsCoverageID = @PCID
		and HistoryDataChangeDate < @New_DataChangeDate
	) a
	order by a.HistoryDataChangeDate desc, a.UpdateNumber desc

	-- Insert values into Temp Table (table variable)
	insert into @HistoryView
		select @PCID, @PersonsID, @EmployersID, @ProductsID, @eeEventsID, @CoverageChangeDate, 
			@New_OptionsID, @New_eeCoverageLevelsID, @New_CoverageEndDate, 
			@New_PayPeriodCost, @New_Volume, @New_DataChangeDate, @New_UpNum, 
			@Old_OptionsID, @Old_eeCoverageLevelsID, @Old_CoverageEndDate, 
			@Old_PayPeriodCost, @Old_Volume, @Old_DataChangeDate, @Old_UpNum 

	-- Set "old" variables to null, because if the next fetch doesn't have any 
	-- records before it (i.e., a new hire record), then the "previous" results 
	-- will be null, but if you try to "select" a null into a local variable on 
	-- top of a non-null value, the non-null value remains anyway.
 	set	@Old_OptionsID		= null
	set	@Old_eeCoverageLevelsID	= null
	set	@Old_CoverageEndDate	= null
	set	@Old_PayPeriodCost	= null
	set	@Old_Volume		= null
	set	@Old_DataChangeDate	= null
	set	@Old_UpNum		= null
	set 	@CoverageChangeDate	= null

	SET	@RecordPosition = @RecordPosition + 1
   end

truncate table #PersonsCoverageHistory
--------------------------------------------------------------------------------------
-- Open Cursor for future-effective changes, located in the AppPersonCoverage table.
-- njohnson 2/19/2004
--------------------------------------------------------------------------------------
if @ParamProductsID = 0  
   	begin
		insert	into #PersonsCoverageHistory(PersonsCoverageID,PersonsID,ProductsID,eeEventID,CoverageChangeDate, 
							OptionsID,eeCoverageLevelsID,CoverageEndDate,PayPeriodCost,
							Volume,HistoryDataChangeDate)
		select  APC.PersonsCoverageID, APC.PersonsID, APC.ProductsID, APC.eeEventID,
			APC.CoverageChangeDate, APC.OptionsID, APC.eeCoverageLevelsID, APC.CoverageEndDate, 
			'PayPeriodCost' = CASE WHEN APC.TaxFlag = '1' THEN APC.PayPeriodCostPre ELSE  APC.PayPeriodCostPost END,
			APC.Volume, APC.DataChangeDate
		from 	AppPersonCoverage APC
		where 	APC.eeApprovalFlagID = 1 and APC.EmployersID = @EmployersID
			and APC.datachangedate >= @BeginDate and APC.datachangedate <= @EndDatePlusOne
		order by 1, APC.DataChangeDate
	end 
else 
	begin
		insert	into #PersonsCoverageHistory(PersonsCoverageID,PersonsID,ProductsID,eeEventID,CoverageChangeDate, 
							OptionsID,eeCoverageLevelsID,CoverageEndDate,PayPeriodCost,
							Volume,HistoryDataChangeDate)
		select  APC.PersonsCoverageID, APC.PersonsID, APC.ProductsID, APC.eeEventID,
			APC.CoverageChangeDate, APC.OptionsID, APC.eeCoverageLevelsID, APC.CoverageEndDate, 
			'PayPeriodCost' = CASE WHEN APC.TaxFlag = '1' THEN APC.PayPeriodCostPre ELSE  APC.PayPeriodCostPost END,
			APC.Volume, APC.DataChangeDate
		from 	AppPersonCoverage APC
		where 	APC.eeApprovalFlagID = 1 and APC.EmployersID = @EmployersID
			and APC.ProductsID = @ParamProductsID
			and APC.datachangedate >= @BeginDate and APC.datachangedate <= @EndDatePlusOne
		order by 1, APC.DataChangeDate
end

SELECT	@RecordCount = count(*), @RecordPosition = 1 FROM #PersonsCoverageHistory

-- Loop through AppCursor to see if there are any matching Products/PersonsCoverageID's 
-- in the PersonCoverage Table; then add the record to @HistoryView table.
while (@RecordPosition <= @RecordCount)
   begin
	SELECT	@PCID = PersonsCoverageID, @PersonsID = PersonsID, @ProductsID = ProductsID, @eeEventsID = eeEventID, 
		@CoverageChangeDate = CoverageChangeDate, @New_OptionsID = OptionsID, 
		@New_eeCoverageLevelsID = eeCoverageLevelsID, @New_CoverageEndDate = CoverageEndDate, 
		@New_PayPeriodCost = PayPeriodCost, @New_Volume = Volume, @New_DataChangeDate = HistoryDataChangeDate
	FROM	#PersonsCoverageHistory
	WHERE	RecordPosition = @RecordPosition

	set @Old_UpNum = -999.9999   -- not used
	set @New_UpNum = -999.9999   -- not used

	select top 1 
		@Old_OptionsID		= x.OptionsID,
		@Old_eeCoverageLevelsID	= x.eeCoverageLevelsID,
		@Old_CoverageEndDate	= x.CoverageEndDate,
		@Old_PayPeriodCost	= x.PayPeriodCost,
		@Old_Volume		= x.Volume,
		@Old_DataChangeDate	= x.DataChangeDate
	from (
		select 	APC.PersonsCoverageID, APC.PersonsID, APC.ProductsID, APC.eeEventID,
			APC.CoverageChangeDate, APC.OptionsID, APC.eeCoverageLevelsID, APC.CoverageEndDate, 
			'PayPeriodCost' = CASE WHEN APC.TaxFlag = '1' THEN APC.PayPeriodCostPre ELSE  APC.PayPeriodCostPost END,
			APC.Volume, APC.DataChangeDate
		from AppPersonCoverage APC
		join (
			select PersonsCoverageID, CoverageChangeDate, DataChangeDate
			from AppPersonCoverage 
			where eeApprovalFlagID = 1 and EmployersID = @EmployersID
			and PersonsCoverageID = @PCID 
			and CoverageChangeDate < @New_DataChangeDate  
		) a
		on  APC.PersonsCoverageID = a.PersonsCoverageID
		and APC.CoverageChangeDate = a.CoverageChangeDate
		and APC.DataChangeDate = a.DataChangeDate
	
	 	union all -- union all approved future-effective changes to the current Coverage record.
	
		select	PC.PersonsCoverageID, PC.PersonsID, PC.ProductsID, PC.eeEventID,
			PC.CoverageChangeDate, PC.OptionsID, PC.eeCoverageLevelsID, PC.CoverageEndDate, 
			'PayPeriodCost' = CASE WHEN PC.TaxFlag = '1' THEN PC.PayPeriodCostPre ELSE  PC.PayPeriodCostPost END,
			PC.Volume, PC.DataChangeDate
		from PersonCoverage PC
		where PersonsCoverageID = @PCID 
	) x order by x.DataChangeDate DESC

	-- insert.
	insert into @HistoryView
		select @PCID, @PersonsID, @EmployersID, @ProductsID, @eeEventsID, @CoverageChangeDate, 
			@New_OptionsID, @New_eeCoverageLevelsID, @New_CoverageEndDate, 
			@New_PayPeriodCost, @New_Volume, @New_DataChangeDate, @New_UpNum, 
			@Old_OptionsID, @Old_eeCoverageLevelsID, @Old_CoverageEndDate, 
			@Old_PayPeriodCost, @Old_Volume, @Old_DataChangeDate, @Old_UpNum 

 	set	@Old_OptionsID		= null
	set	@Old_eeCoverageLevelsID	= null
	set	@Old_CoverageEndDate	= null
	set	@Old_PayPeriodCost	= null
	set	@Old_Volume		= null
	set	@Old_DataChangeDate	= null
	set 	@CoverageChangeDate	= null

	SET	@RecordPosition = @RecordPosition + 1
   end

----------------------------------------------------
-- The final selection.....
select  'PersonsCoverageID' 	= h.PCID,
	'PersonsID'		= h.PersonsID,
	'LastName' 		= P.LastName,
	'FirstName' 		= P.FirstName,
	'SSN' 			= P.SSN,
	'Address' 		= P.Address,
	'Address2' 		= P.Address2,
	'City' 			= P.City,
	'State' 		= P.State,
	'Zip' 			= P.Zip,
	'Class' 		= C.ClassName,
	'HireDate' 		= P.HireDate,
	'Location' 		= EL.[Name],
	'Gender' 		= P.eeGenderID,  
	'ProductOrder'		= Prod.ProductOrder,
	'Product' 		= Prod.ProductName,
	'OldCoverageName' 	= O1.OptionName,
	'OldTier' 		= CL1.CoverageLevelDescription,
	'NewCoverageName' 	= O2.OptionName,
	'NewTier' 		= CL2.CoverageLevelDescription,
	'OldVolume' 		= h.Old_Volume,
	'NewVolume' 		= h.New_Volume,
	'OldDeduction' 		= h.Old_PayPeriodCost,
	'NewDeduction' 		= h.New_PayPeriodCost,
	'OldCovEndDate' 	= h.Old_CoverageEndDate,
	'NewCovEndDate' 	= h.New_CoverageEndDate,
	'Effective Date' 	= h.CoverageChangeDate, 
	'TransactionDate' 	= h.New_DataChangeDate,
	'Event' 		= Ev.EventName,
	'EmployerName' 		= ER.[Name],
	'Scope' 		= case when @ParamProductsID=0 then 'All Products' 
				       else Prod.ProductName end
	, h.Old_UpNum, h.New_UpNum
from @HistoryView h
inner join Persons P on P.PersonsID = h.PersonsID 
inner join Employers ER on ER.EmployersID = h.EmployersID
inner join EmployersLocation EL on P.EmployersLocationID = EL.EmployersLocationID 
				and P.EmployersID = EL.EmployersID 
inner join Products Prod on Prod.ProductsID = h.ProductsID and Prod.EmployersID = ER.EmployersID
inner join Classes C on C.eeClassID = P.eeClassID and C.EmployersID = ER.EmployersID
left outer join Options O1 on O1.OptionsID = h.Old_OptionsID 
				and O1.EmployersID = ER.EmployersID
				and O1.ProductsID = Prod.ProductsID
left outer  join Options O2 on O2.OptionsID = h.New_OptionsID 
				and O2.EmployersID = ER.EmployersID
				and O2.ProductsID = Prod.ProductsID
left outer  join eeCoverageLevels CL1 on CL1.eeCoverageLevelsID = h.Old_eeCoverageLevelsID
left outer  join eeCoverageLevels CL2 on CL2.eeCoverageLevelsID = h.New_eeCoverageLevelsID
inner join eeEvents Ev on Ev.eeEventsID = h.eeEventsID 
where 	-- only show "qualifying" changes...
	(ISNULL(New_eeCoverageLevelsID, -999) <> ISNULL(Old_eeCoverageLevelsID, -999)
	or ISNULL(New_CoverageEndDate, '1/1/1900') <> ISNULL(Old_CoverageEndDate, '1/1/1900')
	or ISNULL(New_PayPeriodCost, -999) <> ISNULL(Old_PayPeriodCost, -999)
	or ISNULL(New_Volume, -999) <> ISNULL(Old_Volume, -999)
	or ISNULL(New_OptionsID, -999) != ISNULL(Old_OptionsID, -999))
and ER.EmployersID = @EmployersID 
and @AdminID in (
	select distinct AdministrationID
	from EmpLocationAdmin
	where EmployersID = @EmployersID
	and EmployersLocationID = P.EmployersLocationID)
order by h.PersonsID, Prod.ProductOrder, h.New_DataChangeDate

drop table #PersonsCoverageHistory

GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

