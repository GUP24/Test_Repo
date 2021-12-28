/****** Object:  Stored Procedure dbo.qry_Brocade_NewHireDefaults    Script Date: 1/10/2005 2:37:23 PM ******/
if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[qry_Brocade_NewHireDefaults]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[qry_Brocade_NewHireDefaults]
GO

SET QUOTED_IDENTIFIER ON 
GO
SET ANSI_NULLS ON 
GO

/****** Object:  Stored Procedure dbo.qry_Brocade_NewHireDefaults    Script Date: 1/10/2005 2:37:23 PM ******/



CREATE PROCEDURE [dbo].[qry_Brocade_NewHireDefaults]
(
  @intPrintSQLOnly int = 0
)


as

/*
Defect 5058 
Summary: requesting a scheduled report to brocade
Description: related to the report request in ttweb 4998

Brocade would like this same report (except only going back 2 months instead of 6) run every month on the 10th and 25th

if possible, i'd like to be on the Job PROCESSED notification list - just to remind me to send the report to the client - or can it be automatically posted to Precept/Proview's FTP site?  if not, I am find sending

njohnson 	7/12/2004 --> Changed V50_Campus_Inc to V55_Campus_Inc

tbui 		1/10/2005 --> Changed V55_Campus_Inc to V60_Campus_Inc

rcollins	4/05/2005 --> Change stored procedure to use dynamic SQL and pull CampusInc name from eeDatabaseName table.
						  Also added debugging parameter @intPrintSQLOnly.  Changes made per TD# 3493
*/


declare @AsOfDate smalldatetime
DECLARE @varSQL as varchar(8000)
DECLARE @varCampus as varchar(200)

Select @varCampus = IncCampusDatabaseName from eeDatabaseName 

select @AsOfDate = dateadd(month, -2, getdate())

SET @varSQL = '	select p.Firstname, p.LastName, p.HireDate, r.ProductName, o.OptionName, et.ElectionName, v.EmployersEventName, c.EventDate, c.AuditLogonID, l.FirstLogon, l.DataChangeDate as ''LogonRecordChangeDate'', p.eePersonStatusID ' +
			  ' from Persons p ' +
    		  '	inner join PersonCOverage c on p.PersonsID = c.PersonsID ' +
    		  '	inner join Products r on c.ProductsID = r.ProductsID ' +
    		  '	inner join Options o on c.OptionsID = o.OptionsID ' +
    		  '	inner join eeElectionType et on c.eeElectionTypeID = et.eeElectionTypeID ' +
    		  '	inner join EmployersEvents v on c.EmployersID = v.EMployersID and c.eeEventID = v.eeEventsID ' +
    		  '	left join ' + @varCampus + '.dbo.Logon l on p.LogonID = l.LogonID ' +
			  ' where p.EMployersID = 15 ' +
			  '	and p.HireDate > ''' + Cast(@AsOfDate as varchar) + ''' ' +
 			  ' and r.IsAutomatic = 0 ' +

			  ' union ' +
			  

			  '	select p.Firstname, p.LastName, p.HireDate, r.ProductName, o.OptionName, et.ElectionName, v.EmployersEventName, c.EventDate, c.AuditLogonID, l.FirstLogon, l.DataChangeDate as ''LogonRecordChangeDate'', p.eePersonStatusID ' +
			  '	from Persons p ' +
              ' inner join AppPersonCOverage c on p.PersonsID = c.PersonsID ' +
              ' inner join Products r on c.ProductsID = r.ProductsID ' +
              ' inner join Options o on c.OptionsID = o.OptionsID ' +
              ' inner join eeElectionType et on c.eeElectionTypeID = et.eeElectionTypeID ' +
              ' inner join EmployersEvents v on c.EmployersID = v.EMployersID and c.eeEventID = v.eeEventsID ' +
              ' left join ' + @varCampus + '.dbo.Logon l on p.LogonID = l.LogonID ' +
			  '	where p.EMployersID = 15  ' +
			  '	and p.HireDate > ''' + Cast(@AsOfDate as varchar) + ''' ' +
			  '	and r.IsAutomatic = 0 ' +
			  '	order by p.HireDate, p.LastName, p.FirstName, r.ProductName ' 
			  
IF (@intPrintSQLOnly = 1)
	BEGIN
		PRINT (@varSQL)
	END
ELSE
	BEGIN
		EXEC (@varSQL)
	END




GO

SET QUOTED_IDENTIFIER OFF 
GO
SET ANSI_NULLS ON 
GO

