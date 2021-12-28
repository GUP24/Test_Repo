/****** Object:  Stored Procedure dbo.sp_update_PTEK_ClassDate_To_HireDate    Script Date: 2002-05-09 11:48:50 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_update_PTEK_ClassDate_To_HireDate]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_update_PTEK_ClassDate_To_HireDate]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_update_PTEK_ClassDate_To_HireDate    Script Date: 2002-05-09 11:48:41 AM ******/
create procedure [dbo].[sp_update_PTEK_ClassDate_To_HireDate](	@intmapEmployersID	AS int,
																@intmapJobsID		AS int)
													
as

BEGIN

/*
** PRODUCTION DATE:
**
** CREATION DATE:		05/06/2002
** AUTHOR: 				Hung Bui
** PURPOSE: 			To update new hires ClassDate to HireDate
**
** MODIFICATION HISTORY:
**
*/

set nocount on

UPDATE	P
SET		ClassDate = HireDate
FROM	Persons50 AS P
WHERE	mapEmployersID = @intmapEmployersID
AND		mapJobsID = @intmapJobsID
AND		CampusPersonsID IS Null

END


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

