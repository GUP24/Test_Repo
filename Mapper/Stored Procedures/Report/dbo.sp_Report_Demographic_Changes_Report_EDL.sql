/****** Object:  Stored Procedure dbo.sp_Report_Demographic_Changes_Report    Script Date: 2002-05-23 4:36:45 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_Report_Demographic_Changes_Report_EDL]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_Report_Demographic_Changes_Report_EDL]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_Report_Demographic_Changes_Report    Script Date: 2002-05-23 4:36:45 PM ******/
create procedure [dbo].[sp_Report_Demographic_Changes_Report_EDL]	
															(
															@intmapEmployersID	AS int,
															@intmapJobsID		AS int
															)

as

BEGIN

/*
** PRODUCTION DATE:
**
** CREATION DATE:			6/26/2003
** AUTHOR: 					Christopher Richards
** PURPOSE: 				To give client a report of the demographic data changes
**
** MODIFICATION HISTORY:	R.Collins		08/24/2005	
**							Replaced Trunc. with Delete From per TD #4018
**							R.Collins		07/78/2008
**							Removed Linked Server & Dynamic SQL
*/

set nocount on

DECLARE	@intmapFileLoadLogID	int

DECLARE @varLSServerName		varchar(255)
DECLARE @varLSDatabaseName		varchar(255)
DECLARE @intLSCurrentDatabase	int
DECLARE @intLSServerAddressesID	int
DECLARE @varLSPrefix			varchar(255)

DECLARE @varSQL					varchar(8000)

/*
	DECLARE @intmapEmployersID int
	DECLARE @intmapJobsID		int
	SET @intmapEmployersID = $		
	SET @intmapJobsID = $	
*/

-- Clean out old data
DELETE FROM mapChangesReport


/*************************************************************************
mapLogChanges TABLE

*************************************************************************/
-- Insert client data from mapLogChanges table into mapChangesReport table


SELECT	DISTINCT 
		E.Name as [Employer Name],
		P.SSN,
		P.FirstName,
		P.LastName,
		mlc.mapFileLoadLogID as [ProductsID],
		mlc.TableName + '.' + mlc.FieldName as [Table and  Field Name],
		mlc.CurrentFieldValue,
		mlc.NewFieldValue,
		GETDATE() as [DataChangeDate]--mfll.FileDateTime

FROM	mapLogChanges AS mlc
		INNER JOIN PersonsCampus AS P 
					ON P.PersonsID = mlc.TableID
		INNER JOIN camEmployers AS E
					ON P.EmployersID = E.EmployersID
		INNER JOIN PersonCoverageCampus PC
					ON P.PersonsID = PC.PersonsID
WHERE	mlc.mapJobsID = @intmapJobsID 
ORDER BY
		E.Name,
		P.SSN,
		mlc.mapFileLoadLogID
		



END
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO
