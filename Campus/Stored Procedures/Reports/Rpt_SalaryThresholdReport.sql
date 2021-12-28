if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[Rpt_SalaryThresholdReport]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[Rpt_SalaryThresholdReport]
GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO



CREATE PROCEDURE dbo.Rpt_SalaryThresholdReport
(
@BeginDate smalldatetime, @EndDate smalldatetime, @LocationID int, @AdminID int, @EmployersID int, @GroupID int 
)

WITH ENCRYPTION
AS

/********************************************************************************
FOR:		[Salary Update Fields Identification]
CAMPUS VERSION: [4.5]
DATE CREATED:	[02/27/2003]
AUTHOR: 	[sdarisipudi]
DESCRIPTION:	This report will identify any employees who has had a current salary
		update that crossed the $50,000 or $100,000 salary threshold causing a 
		change in medical rate.

MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
________________________________________________________________________________
[Date]	   [Your Name]         [Description of Change]

********************************************************************************/

SET NOCOUNT ON

Declare @PersonsID int, @OldSal1Value decimal, @NewSal1Value decimal, @HistoryDataChangeDate smalldatetime

set dateformat mdy
set @BeginDate = ltrim(datepart(mm,@BeginDate)) + '/'+ ltrim(datepart(dd,@BeginDate))+ '/'+ ltrim(datepart(yy,@BeginDate)) 
set @EndDate = dateadd(dd,1,@EndDate)
set @EndDate = ltrim(datepart(mm,@EndDate)) + '/'+ ltrim(datepart(dd,@EndDate))+ '/'+ ltrim(datepart(yy,@EndDate))

Create Table #Temp (PersonsID int, OldSal1Value decimal, NewSal1Value decimal, HistoryDataChangeDate smalldatetime)

-- it's better to open an insensitive cursor for read only action while quering a history table, 
-- else it seriously effects the performance of the procedure -- SD
Declare PSV INSENSITIVE CURSOR for
	select 	PS.PersonsID 
	from 	PersonSalaryValue PS 
		INNER JOIN Persons P ON P.PersonsID = PS.PersonsID 
		INNER JOIN EmpLocationAdmin ELA ON ELA.EmployersLocationID = P.EmployersLocationID AND ELA.EmployersID = P.EmployersID
	where 	ELA.AdministrationID = @AdminID
		AND P.EmployersLocationID = @LocationID 
		AND P.EmployersID = @EmployersID 
		AND PS.DataChangeDate > @BeginDate and PS.DataChangeDate < @EndDate 
		AND PS.PersonsID in (Select PersonsID from PersonSalaryValueHistory PSH Where PS.Salary1Value <> PSH.Salary1Value)
	
open PSV
fetch next from PSV into @PersonsID

While(@@fetch_status=0)
begin

	Declare PSVH scroll cursor for
		select Salary1Value, HistoryDataChangeDate from PersonSalaryValueHistory Where PersonsID = @PersonsID 
		Order by HistoryDataChangeDate ASC, UpdateNumber ASC
	open PSVH
	fetch next from PSVH into @OldSal1Value, @HistoryDataChangeDate 

	While(@@fetch_status=0)
	begin
--		select 'old', @oldSal1Value, @HistoryDataChangeDate
		fetch next from PSVH into @NewSal1Value, @HistoryDataChangeDate
		While (@@fetch_status=0)
		begin
--			select 'new', @NewSal1Value, @HistoryDataChangeDate
			if (@HistoryDataChangeDate > @BeginDate) -- discard old records that were not been changed before begin date
				if ((@OldSal1Value <=50000 and @NewSal1Value > 50000) or (@OldSal1Value > 50000 and @NewSal1Value <= 50000) 
					or (@OldSal1Value <= 100000 and @NewSal1Value > 100000) or (@OldSal1Value >= 100000 and @NewSal1Value < 100000))
					Insert into #Temp Values(@PersonsID, @OldSal1Value, @NewSal1Value, @HistoryDataChangeDate) 
			break
		end
		
		set @OldSal1Value = @NewSal1Value
	end

	Deallocate PSVH
	
	fetch next from PSV into @PersonsID
--	break
end

Deallocate PSV

Select 	C.ClassName AS [Class], 
	P.SSN AS [Employee SSN], 
	P.LastName + ', ' + P.FirstName AS [Employee Name], 
	T.NewSal1Value AS [New Salary], 
	T.OldSal1Value AS [Old Salary], 
	T.HistoryDataChangeDate AS [Salary Change Date], 
	E.Name AS [Employer Name], 
	EL.Name AS [Location] 

from	Persons P INNER JOIN 
	EmployersLocation EL ON EL.EmployersLocationID = P.EmployersLocationID AND EL.EmployersID = P.EmployersID INNER JOIN 
	Classes C ON C.eeClassID = P.eeClassID AND C.EmployersID = P.EmployersID INNER JOIN 
	#Temp T ON T.PersonsID = P.PersonsID INNER JOIN 
	Employers E ON E.EmployersID = P.EmployersID 

Where	E.EmployersID = @EmployersID
	 

Order by T.HistoryDataChangeDate ASC, [Employee Name] ASC


drop table #Temp



GO
SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

GRANT  EXECUTE  ON [dbo].[Rpt_SalaryThresholdReport]  TO [Campus_Reports]
GO

GRANT  EXECUTE  ON [dbo].[Rpt_SalaryThresholdReport]  TO [eeCampus]
GO