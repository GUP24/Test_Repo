SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_MapperPersonsInfo    Script Date: 4/5/2002 10:25:41 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_MapperPersonsInfo]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_MapperPersonsInfo]
GO

CREATE PROCEDURE [dbo].[sp_get_MapperPersonsInfo]
							@intMapEmpID	int,
							@intMapJobID	int

/******************************************************************
Purpose :   This stored procedure will return all rows and columns from Mapper Persons table

Inputs  :	@intMapJobID	map job  id

Returns :   record set

Authors :	Hung Bui	Created		07/30/2001
			Hung Bui	Modified	12/10/2001	Added 'CampusEmployersID' field now since it is required
												on the Persons table in Campus.
												This is needed when we generate the insert statement for Persons table.
			Hung Bui	Modified	05/09/2002	Added code for 4.0
			Hung Bui	Modified	07/19/2002	Clean up for 4.5 Release
			Hung Bui	Modified	09/13/2002	Added code to retrieve DefaultUserPwdFlag, InitialUserName,
												and InitialPassword
			Hung Bui	Modified	03/20/2003	Clean up for 5.0 Release
			Thuy Bui	Modified	07/15/2004	Pull record with change flag = null or = 'S'
			Thuy Bui				02/28/2005	Added 'R' for Rehire
			R. Collins	Modified	10/16/2008	Added new column for EmployeeID
*******************************************************************/

AS

SET NOCOUNT ON

SELECT	TOP 5000 P.*, 
		CE.[CensusLoadUserFlag], 
		E.[InitialUserName],
		E.[InitialPassword],
		P66.[EmployeeID]
FROM	Persons50 AS P
		INNER JOIN Persons66 P66
			ON P66.[SSN] = P.[SSN]
		INNER JOIN camEmployers AS CE
			ON 	CE.[EmployerKey] = CAST(P.mapEmployersID AS varchar)
		LEFT JOIN BAFFInEmployees AS E
			ON 	E.[mapJobsID]	=	P.[mapJobsID]
			AND	E.[SSN] 		= 	P.[SSN]
WHERE	P.[mapJobsID] = @intMapJobID
AND		(
			P.[ChangeFlag] IS NULL OR 
			P.[ChangeFlag] IN ('R', 'S')
		)
ORDER BY	
		P.[SSN]


RETURN


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

