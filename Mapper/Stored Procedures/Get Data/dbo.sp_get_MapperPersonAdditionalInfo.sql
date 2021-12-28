SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_get_MapperPersonAdditionalInfo    Script Date: 4/5/2002 10:25:41 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_get_MapperPersonAdditionalInfo]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_get_MapperPersonAdditionalInfo]
GO

CREATE PROCEDURE [dbo].[sp_get_MapperPersonAdditionalInfo]
							@intMapEmpID	int,
							@intMapJobID	int

/******************************************************************
Purpose :   This stored procedure will return all rows and columns from Mapper PersonAdditionalInfo50 table

Inputs  :	@intMapJobID	map job  id

Returns :   record set

Authors :	Hung Bui	Created		03/20/2002
			Thuy Bui	Modified	07/15/2004	Pull record with change flag = null or = 'S'
			Thuy Bui				02/28/2005	Added 'R' for Rehire
*******************************************************************/

AS

SET NOCOUNT ON

SELECT	PAI.*
FROM	Persons50 AS P
		INNER JOIN PersonAdditionalInfo50 AS PAI
			ON	PAI.[mapJobsID]		=	P.[mapJobsID]
			AND	PAI.[PersonsID]		=	P.[PersonsID]
			AND		(
						PAI.[ChangeFlag] IS NULL OR 
						PAI.[ChangeFlag] IN ('R', 'S')
					)
			--		CampusPersonsID will be updated when Persons record inserted onto Campus DB
			--		We should not have any record that CampusPersonsID is NULL
			AND	PAI.[CampusPersonsID] IS NOT NULL
WHERE	P.[mapJobsID] = @intMapJobID
AND		UPPER(ISNULL(P.[ChangeFlag], '')) 	!= 	'E'
ORDER BY	
		PAI.[PersonsID]


RETURN


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

