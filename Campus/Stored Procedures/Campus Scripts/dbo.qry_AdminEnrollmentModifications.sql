/****** Object:  Stored Procedure dbo.qry_AdminEnrollmentModifications    Script Date: 6/17/2004 10:32:35 AM ******/
if exists (select * from dbo.sysobjects where id = object_id(N'[dbo].[qry_AdminEnrollmentModifications]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[qry_AdminEnrollmentModifications]
GO

SET QUOTED_IDENTIFIER ON 
GO
SET ANSI_NULLS ON 
GO

/****** Object:  Stored Procedure dbo.qry_AdminEnrollmentModifications    Script Date: 6/17/2004 10:32:35 AM ******/



CREATE PROCEDURE [dbo].[qry_AdminEnrollmentModifications]
(
    @FromDateRange smalldatetime = null, 
    @ToDateRange smalldatetime = null,
    @intPrintSQLOnly int = 0
)

AS


/******************************************************************
Purpose :	Query lists enrollment data that has been changed by an Administrator 
    using the "Enrollment Modification" feature (also known as "overrides"). It is 
    used to review and monitor the types of changes being made using the "enrollment
    modification" feature and by whom. 

Inputs  :   @FromDateRange smalldatetime (default = 7 days prior to today)
            @ToDateRange smalldatetime (default = getdate())
		
Authors	:	Karen Beke         6/25/2003

History:	Thuy Bui			06/17/2004		Modified
			Change V50 to V55.

			Nathan Johnson 			01/06/2005		Modified
			Change V55 to V60.
		
			Richard Collins			04/05/2005		Modified
			Change stored procedure to use dynamic SQL and pull CampusInc name 
			from eeDatabaseName table.  Also added debugging parameter @intPrintSQLOnly 
			Changes made per TD# 3493
			
Notes:		

exec 	qry_AdminEnrollmentModifications

exec qry_AdminEnrollmentModifications '6/1/2003'

*******************************************************************/

    if @ToDateRange is null
        set @ToDateRange = GetDate()

    if @FromDateRange is null
        set @FromDateRange = dateadd(day, -7, @ToDateRange)

DECLARE @varSQL as varchar(8000)
DECLARE @varCampus as varchar(200)

Select @varCampus = IncCampusDatabaseName from eeDatabaseName 
--print (@varCampus)
   -- select @FromDateRange, @ToDateRange
SET @varSQL =

    'select e.Name as ''CompanyName'', p.Lastname, p.Firstname, p.SSN, r.ProductName as ''Benefit'', o.OptionName as ''OptionName'', ' +
       ' ''PersonCoverageHistory'' as ''RecordLocation'', replace(replace(h.ReasonText, char(10), ''''), char(13), '''') as ''Reason'', h.HistoryDataChangeDate as ''ModificationDate'', ' +
       ' l.Username as ''ChangedBy'', '''' as ''CoveredDependent''  ' +
    'from PersonCoverageHistory h inner join Persons p on h.PersonsID = p.PersonsID ' +
    '    inner join Employers e on p.EmployersID = e.EmployersID  ' +
    '    inner join Products r on h.ProductsID = r.ProductsID     ' +
    '    inner join Options o on h.OptionsID = o.OptionsID        ' + 
    '    left join ' + @varCampus + '.dbo.Logon l on h.AuditLogonID = l.LogonID   ' +
    '  where h.eeElectionTypeID = 11 and h.ReasonID = 1    ' +
    '  and datediff(day, ''' + Cast (@FromDateRange as varchar)+ ''', h.HistoryDataChangeDate) >= 0 and datediff(day, ''' + Cast (@ToDateRange as varchar) + ''', h.HistoryDataChangeDate) <= 0  ' +

    '  union  ' +

    'select e.Name as ''CompanyName'', p.Lastname, p.Firstname, p.SSN, r.ProductName as ''Benefit'', o.OptionName as ''OptionName'', ' + 
    '   ''AppPersonCoverageHistory'' as ''RecordLocation'', replace(replace(h.ReasonText, char(10), ''''), char(13), '''') as ''Reason'', h.HistoryDataChangeDate as ''ModificationDate'', ' +
    '    l.Username as ''ChangedBy'', '''' as ''CoveredDependent''  ' +
    'from AppPersonCoverageHistory h inner join Persons p on h.PersonsID = p.PersonsID ' +
    '    inner join Employers e on p.EmployersID = e.EmployersID ' +
    '    left join '+ @varCampus + '.dbo.Logon l on h.AuditLogonID = l.LogonID ' +
    '    inner join Products r on h.ProductsID = r.ProductsID ' +
    '    inner join Options o on h.OptionsID = o.OptionsID    ' +
    ' where h.eeElectionTypeID = 11 and h.ReasonID = 1  ' +
    ' and datediff(day, ''' + Cast (@FromDateRange as varchar) + ''', h.HistoryDataChangeDate) >= 0 and datediff(day, ''' + Cast (@ToDateRange as varchar) + ''', h.HistoryDataChangeDate) <= 0 ' +

    ' union ' +

    'select e.Name as ''CompanyName'', p.Lastname, p.Firstname, p.SSN, r.ProductName as ''Benefit'', o.OptionName as ''OptionName'', ' + 
    '    ''PendingPersCoverageHistory'' as ''RecordLocation'', replace(replace(h.ReasonText, char(10), ''''), char(13), '''') as ''Reason'', h.HistoryDataChangeDate as ''ModificationDate'', ' +
    '    l.Username as ''ChangedBy'', '''' as ''CoveredDependent''  ' +
    ' from PendingPersCoverageHistory h inner join Persons p on h.PersonsID = p.PersonsID ' +
    '    inner join Employers e on p.EmployersID = e.EmployersID  ' +
    '    left join ' + @varCampus + '.dbo.Logon l on h.AuditLogonID = l.LogonID  ' +
    '    inner join Products r on h.ProductsID = r.ProductsID  ' +
    '    inner join Options o on h.OptionsID = o.OptionsID     ' +
    ' where h.eeElectionTypeID = 11 and h.ReasonID = 1         ' +
    ' and datediff(day, ''' +Cast (@FromDateRange as varchar)+ ''', h.HistoryDataChangeDate) >= 0 and datediff(day, ''' + Cast (@ToDateRange as varchar)  + ''', h.HistoryDataChangeDate) <= 0 ' +

    ' union ' +

    'select e.Name as ''CompanyName'', p.Lastname, p.Firstname, p.SSN, r.ProductName as ''Benefit'', o.OptionName as ''OptionName'',  ' +
    '    ''DependentCoverageHistory'' as ''RecordLocation'', replace(replace(dh.ReasonText, char(10), ''''), char(13), '''') as ''Reason'', dh.HistoryDataChangeDate as ''ModificationDate'', ' + 
    '    l.Username as ''ChangedBy'', d.Firstname + '' '' + d.Lastname as ''CoveredDependent'' ' +
    ' from DependentCoverageHistory dh ' +
    '    inner join Dependents d on dh.DependentsID = d.DependentsID  ' +
    '    inner join Persons p on d.PersonsID = p.PersonsID  ' +
    '    inner join Employers e on p.EmployersID = e.EmployersID  ' +
    '    left join ' + @varCampus + '.dbo.Logon l on dh.AuditLogonID = l.LogonID ' +
    '    left join ( PersonCoverage c ' +
    '                inner join Products r on c.ProductsID = r.ProductsID  ' +
    '                inner join Options o on c.OptionsID = o.OptionsID     ' +
    '              ) on dh.PersonsCoverageID = c.PersonsCoverageID         ' +
    ' where dh.eeElectionTypeID = 11 and dh.ReasonID = 1  ' +
    ' and datediff(day, ''' + Cast (@FromDateRange as varchar) + ''', dh.HistoryDataChangeDate) >= 0 and datediff(day, ''' + Cast (@ToDateRange as varchar) + ''', dh.HistoryDataChangeDate) <= 0 ' +

    ' union ' +
    
    ' select e.Name as ''CompanyName'', p.Lastname, p.Firstname, p.SSN, isnull(r.ProductName, pr.ProductName) as ''Benefit'', isnull(o.OptionName, po.OptionName) as ''OptionName'', ' +
    '    ''AppDependentCoverageHistory'' as ''RecordLocation'', replace(replace(dh.ReasonText, char(10), ''''), char(13), '''') as ''Reason'', dh.HistoryDataChangeDate as ''ModificationDate'', ' +
    '    l.Username as ''ChangedBy'', d.Firstname + '' '' + d.Lastname as ''CoveredDependent''  ' +
    ' from AppDependentCoverageHistory dh ' +
    '    inner join Dependents d on dh.DependentsID = d.DependentsID ' +
    '    inner join Persons p on d.PersonsID = p.PersonsID           ' + 
    '    inner join Employers e on p.EmployersID = e.EmployersID     ' +
    '    left join ' + @varCampus + '.dbo.Logon l on dh.AuditLogonID = l.LogonID  ' +
    '    left join ( AppPersonCoverage c  ' +
    '                inner join Products r on c.ProductsID = r.ProductsID  ' +
    '                inner join Options o on c.OptionsID = o.OptionsID     ' + 
    '              ) on dh.PersonsCoverageID = c.PersonsCoverageID         ' +
    '    left join ( PersonCoverage pc                                     ' + 
    '                inner join Products pr on pc.ProductsID = pr.ProductsID ' +
    '                inner join Options po on pc.OptionsID = po.OptionsID    ' +
    '              ) on dh.PersonsCoverageID = pc.PersonsCoverageID          ' +
    ' where dh.eeElectionTypeID = 11 and dh.ReasonID = 1  ' +
    ' and datediff(day, ''' + Cast (@FromDateRange as varchar) + ''' , dh.HistoryDataChangeDate) >= 0 and datediff(day, ''' + Cast (@ToDateRange as varchar)  + ''', dh.HistoryDataChangeDate) <= 0 '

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

