SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_update_ChangeFlag    Script Date: 4/5/2002 10:25:45 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_update_ChangeFlag]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_update_ChangeFlag]
GO

CREATE PROCEDURE [dbo].[sp_update_ChangeFlag]
	@vcTableName		varchar(30),
	@vcKeyName		varchar(30),
	@intKeyValue		int,
	@cChangeFlag		char(1)

/******************************************************************
Purpose :   This stored procedure will update the Mapper ChangeFlag field in any 
		specified table

Inputs  :		@vcTableName	table name
		@vcKeyName	key field name
		@intKeyValue	key field value
		@cChangeFlag	new change flag value

Returns :   	error number

Authors :	Hung Bui	Created		08/01/2001
*******************************************************************/

AS

SET NOCOUNT ON

DECLARE @intErrNo	int
DECLARE @vcSql	varchar(255)

SET @vcSql = 'UPDATE ' + @vcTableName + char(13)
SET @vcSql = @vcSql + 'SET ChangeFlag = ''' + @cChangeFlag + '''' + char(13)
SET @vcSql = @vcSql + 'WHERE ' + @vcKeyName + ' = ' + CONVERT(varchar(30), @intKeyValue)

EXEC(@vcSql)

SELECT @intErrNo = @@ERROR

RETURN @intErrNo






GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

