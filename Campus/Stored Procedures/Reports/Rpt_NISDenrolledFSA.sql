if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Rpt_NISDenrolledFSA]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_NISDenrolledFSA]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

/**************************************************************************************************
FOR:		Rpt_NISDenrolledFSA
CAMPUS VERSION:	4.5.01 
DATE CREATED:	[02/16/2003] 
AUTHOR: 	[Sdarisipudi]
DESCRIPTION:	
MODIFICATION HISTORY:
DATE		MODIFIED BY	DESCRIPTION
___________________________________________________________________________________________________
4/23/2003	sdarisipudi	Changed to V5.0
1/22/2004	njohnson	Changed the first temp table.  ttweb 5796.
***************************************************************************************************/


CREATE PROCEDURE dbo.Rpt_NISDenrolledFSA
(@RunDate datetime, @HFSAProdKey int, @DFSAProdKey int, @PTSProdKey int, @AdminID int, @EmployersID int, @GroupID int)
WITH ENCRYPTION
AS

SET NOCOUNT ON

/*------------------------------------------------------------------------------------
  First we get a derived table with PTA, HFSA, and DFSA columns with the value of '1'
  if the EE is enrolled in this option, and '0' if not.  It looks like this:
  
  PersonsID	PTS	HFSA	DFSA
  ---------	---	----	----
  1001		  0 	   1	   0
  1001		  0 	   0	   1

  ... Then this table is grouped by PersonsID, using the "HAVING" clause to return 
  only EEs where the SUM of PTS is zero, but the SUM of either HFSA or DFSA is '1'.  
  This is selected into the first Temp table (#Persons), and iterated through to get 
  the coverage dates below.
  --------------------------------------------------------------------------------------*/

Declare @curPersonsID Int
create table #Persons (PersonsID Int)
Insert into #Persons 
  Select a.PersonsID
  from (
       Select PersonsID,
       'PTS'  = case when P.EmployerKey = cast(@PTSProdKey as varchar(50)) then 1 else 0 end,
       'HFSA' = case when P.EmployerKey = cast(@HFSAProdKey as varchar(50)) then 1 else 0 end,
       'DFSA' = case when P.EmployerKey = cast(@DFSAProdKey as varchar(50)) then 1 else 0 end
       from Personcoverage PC 
       Inner join Products P on PC.ProductsID = P.ProductsID and PC.EmployersID = P.EmployersID 
       inner join Options O on PC.OptionsID = O.OptionsID and PC.ProductsID = O.ProductsID and PC.EmployersID = O.EmployersID 
       where 
             P.EmployersID = @EmployersID 
         and datediff(day, PC.CoverageChangedate, @RunDate) >=0 
         and (PC.CoverageEndDate is null or datediff(day, @RunDate, PC.CoverageEnddate)> 0) 
         and O.OptoutFlag = 0  
         and PC.EmployersID = @EmployersID
       Union	
       Select PersonsID,
       'PTS'  = case when P.EmployerKey = cast(@PTSProdKey as varchar(50)) then 1 else 0 end,
       'HFSA' = case when P.EmployerKey = cast(@HFSAProdKey as varchar(50)) then 1 else 0 end,
       'DFSA' = case when P.EmployerKey = cast(@DFSAProdKey as varchar(50)) then 1 else 0 end
       from AppPersoncoverage PC 
       Inner join Products P on PC.ProductsID = P.ProductsID and PC.EmployersID = P.EmployersID 
       inner join Options O on PC.OptionsID = O.OptionsID and PC.ProductsID = O.ProductsID and PC.EmployersID = O.EmployersID
       where 
             P.EmployersID = @EmployersID 
         and datediff(day, PC.CoverageChangedate, @RunDate) >=0
         and(PC.CoverageEndDate is null or datediff(day, @RunDate, PC.CoverageEnddate)> 0) 
         and O.OptoutFlag = 0
         and PC.EmployersID = @EmployersID
  ) a
  group by a.PersonsID 
  having sum(a.PTS) = 0 and (sum(a.HFSA) <> 0 or sum(a.DFSA) <> 0)



/*------------------------------------------------------------------------------------
  Create the Temp tables to get the coverage dates.
  --------------------------------------------------------------------------------------*/
Create table #HFSA (PersonsID Int, ProductsID Int, OptionsID Int, CoverageBegindate SmallDatetime, CoverageChangedate SmallDateTime,
		CoverageEndDate SmallDateTime, GoalAmount Decimal(18,2), Status varchar(50), SaveOrder Int)
Create table #DFSA (PersonsID Int, ProductsID Int, OptionsID Int, CoverageBegindate SmallDatetime, CoverageChangedate SmallDateTime,
		CoverageEndDate SmallDateTime, GoalAmount Decimal(18,2), Status varchar(50), SaveOrder Int)

/*------------------------------------------------------------------------------------
  Loop through the #Persons temp table and get coverage dates for each.
  --------------------------------------------------------------------------------------*/
Declare curNISD cursor for 
	Select PersonsID from #Persons
Open curNISD
fetch Next from curNISD into @curPersonsID
while @@Fetch_Status = 0
  Begin
    Insert into #HFSA
    Select Top 1 cons.* 
    from
     (Select PC.PersonsID, P.ProductsID, O.OptionsID, PC.CoverageBegindate, PC.CoverageChangeDate, 
             PC.CoverageEndDate, PC.GoalAmount, 'Status' = 'Approved', 'SaveOrder' = 0
      from Personcoverage PC 
      Inner join Products P on PC.ProductsID = P.ProductsID and PC.EmployersID = P.EmployersID 
      inner join Options O on PC.OptionsID = O.OptionsID and PC.ProductsID = O.ProductsID and PC.EmployersID = O.EmployersID 
      where P.EmployerKey = cast(@HFSAProdKey as varchar(50)) 
        and P.EmployersID = @EmployersID 
        and datediff(day, PC.CoverageChangedate, @RunDate) >=0 
        and (PC.CoverageEndDate is null or datediff(day, @RunDate, PC.CoverageEnddate)> 0) 
        and O.OptoutFlag = 0  
        and PC.PersonsID = @curPersonsID
      union
      Select APC.PersonsID, P.ProductsID, O.OptionsID, APC.CoverageBegindate, 
             APC.CoverageChangeDate, APC.CoverageEndDate, APC.GoalAmount,
             'Status' = Case eeApprovalFlagID When 1 then 'Approved' When 2 then 'Pending' End, 
             SaveOrder
      from AppPersoncoverage APC 
      Inner join Products P on APC.ProductsID = P.ProductsID and APC.EmployersID = P.EmployersID 
      inner join Options O on APC.OptionsID = O.OptionsID and APC.ProductsID = O.ProductsID and APC.EmployersID = O.EmployersID 
      where P.EmployerKey = cast(@HFSAProdKey as varchar(50)) 
        and P.EmployersID = @EmployersID 
        and datediff(day, APC.CoverageChangedate, @RunDate) >=0 
        and (APC.CoverageEndDate is null or datediff(day, @RunDate, APC.CoverageEnddate)> 0) 
        and O.OptoutFlag = 0 
        and APC.PersonsID = @curPersonsID
     ) Cons 
     order by Cons.SaveOrder Desc

    Insert into #DFSA
    Select Top 1 cons1.* 
      from
      (Select PC.PersonsID, P.ProductsID, O.OptionsID, PC.CoverageBegindate, PC.CoverageChangeDate, 
              PC.CoverageEndDate, PC.GoalAmount, 'Status' = 'Approved', 'SaveOrder' = 0
       from PersonCoverage PC 
       Inner join Products P on PC.ProductsID = P.ProductsID and PC.EmployersID = P.EmployersID 
       inner join Options O on PC.OptionsID = O.OptionsID and PC.ProductsID = O.ProductsID and PC.EmployersID = O.EmployersID 
       where P.EmployerKey = cast(@DFSAProdKey as varchar(50)) 
         and P.EmployersID = @EmployersID 
         and datediff(day, PC.CoverageChangedate, @RunDate) >=0 
         and (PC.CoverageEndDate is null or datediff(day, @RunDate, PC.CoverageEnddate)> 0) 
         and O.OptoutFlag = 0 
         and PC.PersonsID = @curPersonsID
       union
       Select APC.PersonsID, P.ProductsID, O.OptionsID, APC.CoverageBegindate, APC.CoverageChangeDate, 
              APC.CoverageEndDate, APC.GoalAmount,
              'Status' = Case eeApprovalFlagID When 1 then 'Approved' When 2 then 'Pending' End, 
              SaveOrder
       from AppPersonCoverage APC 
       Inner join Products P on APC.ProductsID = P.ProductsID and APC.EmployersID = P.EmployersID 
       inner join Options O on APC.OptionsID = O.OptionsID and APC.ProductsID = O.ProductsID and APC.EmployersID = O.EmployersID 
       where P.EmployerKey = cast(@DFSAProdKey as varchar(50)) 
         and P.EmployersID = @EmployersID 
         and datediff(day, APC.CoverageChangedate, @RunDate) >=0 
         and (APC.CoverageEndDate is null or datediff(day, @RunDate, APC.CoverageEnddate)> 0) 
         and O.OptoutFlag = 0 
         and APC.PersonsID = @curPersonsID
      ) Cons1 order by Cons1.SaveOrder Desc

    fetch Next from curNISD into @curPersonsID
  End

Close curNISD
Deallocate curNISD

/*------------------------------------------------------------------------------------
  Select the result of the stored procedure.
  --------------------------------------------------------------------------------------*/
SELECT DISTINCT 
	'Social Security Number' = P.SSN,	
	'Name' 			 = P.LastName + ', ' + P.FirstName + '  ' + ISNULL(P.MiddleName,' '),
	'Email' 		 = P.Email,
	'Phone Number'		 = P.HomePhone,
	'Status'		 = EPS.PersonStatusName,
	'Location' 		 = EL.Name,
	'Pay Cycle' 		 = PCY.PayCycleName,
	'HCFSA Coverage Amount' 	= HFSA.GoalAmount, 
	'HCFSA Coverage Effective Date' = HFSA.CoverageChangedate, 
	'HCFSA Coverage End Date'	= HFSA.CoverageEnddate, 
	'HCFSA Status' 			= HFSA.Status,
	'DCFSA Coverage Amount' 	= DFSA.GoalAmount,
	'DCFSA Coverage Effective Date' = DFSA.CoverageChangeDate, 
	'DCFSA Coverage End Date' 	= DFSA.CoverageEndDate, 
	'DCFSA Status' 			= DFSA.Status
FROM
	Persons P 
	INNER JOIN EmployersLocation EL ON EL.EmployersLocationID = P.EmployersLocationID
	INNER JOIN EmpLocationAdmin ON EmpLocationAdmin.EmployersLocationID = P.EmployersLocationID
	INNER JOIN EmployerPersonStatus EPS ON EPS.eePersonStatusID = P.eePersonStatusID AND EPS.EmployersID = P.EmployersID 
	INNER JOIN PayCycle PCY ON PCY.PayCycleID = P.PayCycleID AND PCY.EmployersID = P.EmployersID 
	INNER JOIN #Persons PTemp on P.PersonsID = PTemp.PersonsID
	Left Outer JOIN #HFSA HFSA ON P.PersonsID = HFSA.PersonsID	
	Left Outer Join #DFSA DFSA ON P.PersonsID = DFSA.PersonsID	
WHERE 
	EmpLocationAdmin.AdministrationID = @AdminID
	AND P.EmployersID = @EmployersID


/*------------------------------------------------------------------------------------
  Clean up.
  --------------------------------------------------------------------------------------*/
Drop Table #Persons
Drop Table #HFSA
Drop Table #DFSA


GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

GRANT  EXECUTE  ON [dbo].[Rpt_NISDenrolledFSA]  TO [eeCampus]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_NISDenrolledFSA]  TO [Campus_Reports]
GO

