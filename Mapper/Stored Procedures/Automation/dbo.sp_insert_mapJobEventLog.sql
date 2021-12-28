/****** Object:  StoredProcedure [dbo].[sp_insert_mapJobEventLog]    Script Date: 04/04/2013 14:15:53 ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

/********************************************************************
Created : 13 Feb 2013
Author	: Yana Roze
Purpose : Insert new record into the mapBAJobAutomationEventLog table 
*********************************************************************/
CREATE PROCEDURE [stage].[sp_insert_mapJobEventLog]	(
										@intMapJobID		int,
										@dateChangeDate		datetime,
										@varFileDir			varchar(255),
										@varFileName		varchar(500),
										@varFileState		varchar(50),
										@intQueueID			int,
										@userId				varchar(50)
										)

AS

INSERT 	INTO [mapBAJobAutomationEventLog]
		(
		[mapJobsID],
		[DataChangeDate],
		[Directory],
		[FileName] ,	
		[FileState],
		[QueueID],
		[UserId]
		)
SELECT 
		@intMapJobID		int,
		@dateChangeDate		datetime,
		@varFileDir			varchar,
		@varFileName		varchar,
		@varFileState		varchar,
		@intQueueID			int,
		@userId		

GO

EXEC DBA.StageToDbo

GO