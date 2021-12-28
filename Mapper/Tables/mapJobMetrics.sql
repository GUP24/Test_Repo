IF EXISTS (
	SELECT	*
	FROM	sysobjects
	WHERE	id		= object_id(N'[dbo].[mapJobMetrics]')
		AND	Type	= 'u')
	DROP TABLE [dbo].[mapJobMetrics]
	

CREATE TABLE [dbo].[mapJobMetrics](
	[mapMetricID]		[int] IDENTITY(1,1)			NOT NULL,
	[Parameter]			[varchar](200)				NULL,
	[PeriodEnding]		[date]						NULL,
	[Measurement]		[int]						NULL,
	[DataChangeDate]	[dbo].[RecordChangeDate]	NULL,
	[AuditLogonID]		[varchar](50)				NULL,
 CONSTRAINT [PK_mapJobMetrics] PRIMARY KEY NONCLUSTERED 
(
	[mapMetricID] ASC
)WITH (PAD_INDEX  = OFF, STATISTICS_NORECOMPUTE  = OFF, IGNORE_DUP_KEY = OFF, ALLOW_ROW_LOCKS  = ON, ALLOW_PAGE_LOCKS  = ON) ON [PRIMARY]
) ON [PRIMARY]

GO



INSERT INTO	mapJobMetrics
		([Parameter],[PeriodEnding],[DataChangeDate],[AuditLogonID])
SELECT	'TOTAL Active Jobs', GETDATE(), GETDATE(), 'CDJ07'
GO

INSERT INTO	mapJobMetrics
		([Parameter],[PeriodEnding],[DataChangeDate],[AuditLogonID])
SELECT	'Actively Scheduled Jobs per Month', '1/31/2012', GETDATE(), 'CDJ07'
GO

INSERT INTO	mapJobMetrics
		([Parameter],[PeriodEnding],[DataChangeDate],[AuditLogonID])
SELECT	'Newly Scheduled Jobs per Month', '1/31/2012', GETDATE(), 'CDJ07'
GO

INSERT INTO	mapJobMetrics
		([Parameter],[PeriodEnding],[DataChangeDate],[AuditLogonID])
SELECT	'Actively Scheduled Jobs per Month', GETDATE(), GETDATE(), 'CDJ07'
GO

INSERT INTO	mapJobMetrics
		([Parameter],[PeriodEnding],[DataChangeDate],[AuditLogonID])
SELECT	'Newly Scheduled Jobs per Month', GETDATE(), GETDATE(), 'CDJ07'
GO
