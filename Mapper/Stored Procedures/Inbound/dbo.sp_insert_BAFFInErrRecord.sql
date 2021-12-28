SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_insert_BAFFInErrRecord    Script Date: 4/5/2002 10:25:42 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_insert_BAFFInErrRecord]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_insert_BAFFInErrRecord]
GO

CREATE PROCEDURE [dbo].[sp_insert_BAFFInErrRecord]
	@imapEmployersID	int,
	@imapJobsID		int,
	@imapFileLoadLogID	int,
	@vcRecordData	varchar(1000)

AS

SET NOCOUNT ON

INSERT INTO BAFFInErrRecord(mapEmployersID, mapJobsID, mapFileLoadLogID, RecordData)
VALUES(@imapEmployersID, @imapJobsID, @imapFileLoadLogID, @vcRecordData)

IF @@ERROR != 0 
	RAISERROR('Unable to insert new record into BAFFInErrRecord table.', 16, 1)

RETURN
GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

