/****** Object:  Stored Procedure dbo.sp_insert_mapJobsEmailRequests    Script Date: 2002-09-09 4:42:52 PM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_insert_mapJobsEmailRequests]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_insert_mapJobsEmailRequests]
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_insert_mapJobsEmailRequests    Script Date: 2002-09-09 4:42:52 PM ******/

create procedure dbo.sp_insert_mapJobsEmailRequests(@intmapJobsID	int,
													@eeEmailTypesID	smallint,
													@bSentFlag		bit,
													@dtSentTime		smalldatetime,
													@vcFullFileName	varchar(255),
													@EncryptFlag	bit)

as

BEGIN

/*
** PRODUCTION DATE:
**
** CREATION DATE:			04/15/2002
** AUTHOR: 					Hung Bui
** PURPOSE: 				To insert a record into mapJobsEmailRequests table
**
** MODIFICATION HISTORY:
**
*/

INSERT	INTO mapJobsEmailRequests
VALUES	(@intmapJobsID, @eeEmailTypesID, @bSentFlag, @dtSentTime, @EncryptFlag)

END


GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

