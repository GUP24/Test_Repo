
if exists (select * from sysobjects where id = object_id(N'[dbo].[STP_GetSalaryValueBySalaryType]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[STP_GetSalaryValueBySalaryType]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
/********************************************************************************
FOR:		Getting Salary based of Salary Type used in Application for current year and Next year
CAMPUS VERSION: [4.5]
DATE CREATED:	06/22/2002
AUTHOR: 	Pradeep Kumar

MODIFICATION HISTORY:
DATE       MODIFIED BY         DESCRIPTION
________________________________________________________________________________
[Date]	   	[Your Name]         [Description of Change]
01/17/2003	Tamara		    Changed float to decimal
07/15/2004	yogesh			cleaned up the stored procedure to run more efficiently
********************************************************************************/

CREATE PROCEDURE dbo.STP_GetSalaryValueBySalaryType
(
@intPersonsID int,
@intSalaryTypeID int,
@intNextYearFlag int,
@fltSalaryValue decimal(18,2) output
)

/** Test Code

declare @intPersonsID int,
@intSalaryTypeID int,
@intNextYearFlag int,
@fltSalaryValue decimal(18,2)


Select @intPersonsID = 111701,@intSalaryTypeID =1,@intNextYearFlag = 1

**/

AS
If @intNextYearFlag = 0
	Select @fltSalaryValue = Case When (@intSalaryTypeID = 1) then isnull(Salary1Value,0.0)
								When (@intSalaryTypeID = 2) then isnull(Salary2Value,0.0)
								When (@intSalaryTypeID = 3) then isnull(Salary3Value,0.0)
								When (@intSalaryTypeID = 4) then isnull(Salary4Value,0.0)
								When (@intSalaryTypeID = 5) then isnull(Salary5Value,0.0)
								When (@intSalaryTypeID = 6) then isnull(Salary6Value,0.0)
								When (@intSalaryTypeID = 7) then isnull(Salary7Value,0.0)
							Else 0 End
	from PersonSalaryValue Where PersonsID = @intPersonsID
else if @intNextYearFlag = 1 -- Next Year Salary
	Select @fltSalaryValue = Case When (@intSalaryTypeID = 1) then isnull(Salary1Value,0.0)
								When (@intSalaryTypeID = 2) then isnull(Salary2Value,0.0)
								When (@intSalaryTypeID = 3) then isnull(Salary3Value,0.0)
								When (@intSalaryTypeID = 4) then isnull(Salary4Value,0.0)
								When (@intSalaryTypeID = 5) then isnull(Salary5Value,0.0)
								When (@intSalaryTypeID = 6) then isnull(Salary6Value,0.0)
								When (@intSalaryTypeID = 7) then isnull(Salary7Value,0.0)
							Else 0 End
	from NextYearSalaries Where PersonsID = @intPersonsID

--select @fltSalaryValue	
GO
SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
