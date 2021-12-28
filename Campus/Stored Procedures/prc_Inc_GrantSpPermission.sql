if exists (select * from sysobjects where id = object_id(N'[dbo].[prc_GrantSpPermission]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[prc_GrantSpPermission]
GO

SET QUOTED_IDENTIFIER  OFF    
SET ANSI_NULLS  ON 
GO

CREATE PROCEDURE prc_GrantSpPermission  AS
 
/* ------------------------------------------------------------
PROCEDURE: prc_GrantStPermission
 
DESCRIPTION: Grants Execute permissions on all stored procedures in database Campus_Inc for Login eeCampus 
 
AUTHOR: Henry Luo 6/13/02  
------------------------------------------------------------ */
 
DECLARE @ExecSQL varchar(100)
 
DECLARE curGrants CURSOR FOR
      	SELECT 'GRANT EXECUTE ON ' + NAME + ' TO eeCampus' 
        	FROM.SYSOBJECTS 
        	WHERE TYPE = 'P' 
        	AND name not like 'dt_%' 
 	AND uid = 1
 
OPEN curGrants
 
FETCH NEXT FROM curGrants
INTO @ExecSQL
 
WHILE @@FETCH_STATUS = 0
 
BEGIN -- this will loop thru all procs and grant Execute privileges on each one
 
Exec(@ExecSQL)
IF @@ERROR <> 0
BEGIN
    RETURN 1  -- return 1 if there is an error 
END 

Print @ExecSQL

FETCH NEXT FROM curGrants INTO @ExecSQL

END
 
CLOSE curGrants
DEALLOCATE curGrants

GO

SET QUOTED_IDENTIFIER  OFF    
SET ANSI_NULLS  ON 
GO

